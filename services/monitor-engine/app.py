"""Shared Cinema Signal monitor worker.

Runs on Railway alongside the existing BMS monitor. It checks one provider target,
persists observations in Supabase and fans an availability event out to every
subscribed alert. All outbound provider calls use server-only bearer credentials.
"""
from __future__ import annotations

import hashlib
import os
from datetime import datetime, timedelta, timezone
from typing import Any

import httpx
from fastapi import FastAPI, Header, HTTPException

app = FastAPI(title="Cinema Signal monitor engine")
SUPABASE_URL = os.environ.get("SUPABASE_URL", "").rstrip("/")
SUPABASE_SERVICE_ROLE_KEY = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "")
BMS_URL = os.environ.get("BMS_MONITOR_URL", "").rstrip("/")
BMS_TOKEN = os.environ.get("BMS_MONITOR_API_TOKEN", "")
RESEND_API_KEY = os.environ.get("RESEND_API_KEY", "")
ALERT_FROM_EMAIL = os.environ.get("ALERT_FROM_EMAIL", "")
CRON_SECRET = os.environ.get("CRON_SECRET", "")

def headers(prefer: str | None = None) -> dict[str, str]:
    h = {"apikey": SUPABASE_SERVICE_ROLE_KEY, "Authorization": f"Bearer {SUPABASE_SERVICE_ROLE_KEY}", "Content-Type": "application/json"}
    if prefer: h["Prefer"] = prefer
    return h

def now() -> str:
    return datetime.now(timezone.utc).isoformat()

async def sb(client: httpx.AsyncClient, method: str, table: str, *, params: dict | None = None, body: Any = None, prefer: str | None = None) -> Any:
    response = await client.request(method, f"{SUPABASE_URL}/rest/v1/{table}", params=params, json=body, headers=headers(prefer))
    response.raise_for_status()
    return response.json() if response.content else None

def show_event_key(target_id: str, show: dict, category: dict) -> str:
    raw = "|".join([target_id, str(show.get("venue_code")), str(show.get("session_id")), str(show.get("date_code")), str(category.get("name"))])
    return hashlib.sha256(raw.encode()).hexdigest()[:32]

async def fetch_bms(client: httpx.AsyncClient, target: dict) -> dict:
    if not BMS_URL or not BMS_TOKEN: raise RuntimeError("BMS monitor credentials are not configured")
    response = await client.post(f"{BMS_URL}/api/v1/run-sync", json={"movie": target["movie_key"], "city": target["city"], "theatre": target["theatre_filter"]}, headers={"Authorization": f"Bearer {BMS_TOKEN}"})
    response.raise_for_status()
    return response.json()

async def deliver_email(client: httpx.AsyncClient, email: str, subject: str, html: str) -> str | None:
    if not (RESEND_API_KEY and ALERT_FROM_EMAIL): return None
    response = await client.post("https://api.resend.com/emails", headers={"Authorization": f"Bearer {RESEND_API_KEY}"}, json={"from": ALERT_FROM_EMAIL, "to": [email], "subject": subject, "html": html})
    response.raise_for_status()
    return response.json().get("id")

async def user_email(client: httpx.AsyncClient, user_id: str) -> str | None:
    response = await client.get(f"{SUPABASE_URL}/auth/v1/admin/users/{user_id}", headers=headers())
    if response.status_code == 404:
        return None
    response.raise_for_status()
    return response.json().get("email")

async def process_target(client: httpx.AsyncClient, target: dict) -> dict:
    if target["provider"] != "bookmyshow":
        raise RuntimeError(f"Provider adapter for {target['provider']} has not been configured")
    result = await fetch_bms(client, target)
    if result.get("status") not in ("open", "not_open"):
        raise RuntimeError(result.get("detail") or result.get("status") or "Provider check failed")
    checked = now()
    observations = []
    new_events = []
    for show in result.get("shows", []):
        for category in show.get("categories", []) or [{"name": "Standard", "price": None, "status": "UNKNOWN"}]:
            event_key = show_event_key(target["id"], show, category)
            observations.append({"target_id": target["id"], "provider_show_id": str(show.get("session_id", "")), "cinema_name": show.get("venue_name") or "Unknown cinema", "show_date": show.get("date_code") or None, "show_time": show.get("time") or None, "format": show.get("screen_attr") or "", "category": category.get("name") or "Standard", "price": category.get("price") or None, "currency": "INR", "availability": category.get("status") or "UNKNOWN", "official_booking_url": result.get("movie", {}).get("url"), "observed_at": checked})
            if str(category.get("status", "")).upper() not in {"SOLD_OUT", "UNAVAILABLE", "3"}:
                new_events.append((event_key, show, category))
    if observations: await sb(client, "POST", "showtime_observations", body=observations, prefer="resolution=ignore-duplicates")
    state = "ON_SALE" if observations else "LISTED_NOT_ON_SALE"
    await sb(client, "PATCH", "provider_targets", params={"id": f"eq.{target['id']}"}, body={"state": state, "last_checked_at": checked, "next_check_at": (datetime.now(timezone.utc) + timedelta(seconds=target["interval_seconds"])).isoformat(), "last_error": None})
    links = await sb(client, "GET", "target_alerts", params={"select": "alert_id,alerts(id,movie,user_id,paused)", "target_id": f"eq.{target['id']}"})
    sent = 0
    for event_key, show, category in new_events:
        for link in links:
            alert = link.get("alerts") or {}
            if alert.get("paused"): continue
            delivery = await sb(client, "POST", "notification_deliveries", body={"alert_id": alert["id"], "target_id": target["id"], "channel": "email", "event_key": event_key, "status": "queued"}, prefer="resolution=ignore-duplicates,return=representation")
            if not delivery: continue
            email = await user_email(client, alert["user_id"])
            if not email: continue
            subject = f"Tickets available: {alert['movie']}"
            booking = result.get("movie", {}).get("url", "")
            html = f"<h2>{alert['movie']}</h2><p>{show.get('venue_name')} · {show.get('time')} · {category.get('name')} · ₹{category.get('price')}</p><p><a href='{booking}'>Open official booking</a></p>"
            try:
                message_id = await deliver_email(client, email, subject, html)
                if message_id:
                    await sb(client, "PATCH", "notification_deliveries", params={"id": f"eq.{delivery[0]['id']}"}, body={"status": "sent", "sent_at": now(), "provider_message_id": message_id})
                    sent += 1
            except Exception as exc:
                await sb(client, "PATCH", "notification_deliveries", params={"id": f"eq.{delivery[0]['id']}"}, body={"status": "failed", "error": str(exc)[:400]})
    return {"target_id": target["id"], "observations": len(observations), "notifications_sent": sent}

@app.get("/healthz")
async def healthz(): return {"ok": True, "supabase": bool(SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY), "bookmyshow": bool(BMS_URL and BMS_TOKEN)}

@app.post("/run-due")
async def run_due(x_cron_secret: str | None = Header(default=None)):
    if not CRON_SECRET or x_cron_secret != CRON_SECRET:
        raise HTTPException(401, "Invalid scheduler credential")
    if not (SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY): raise HTTPException(503, "Supabase service credentials are not configured")
    async with httpx.AsyncClient(timeout=30) as client:
        targets = await sb(client, "GET", "provider_targets", params={"select": "*", "active": "eq.true", "or": f"(next_check_at.is.null,next_check_at.lte.{now()})", "order": "next_check_at.asc", "limit": "20"})
        completed, errors = [], []
        for target in targets:
            try: completed.append(await process_target(client, target))
            except Exception as exc:
                errors.append({"target_id": target["id"], "error": str(exc)[:400]})
                await sb(client, "PATCH", "provider_targets", params={"id": f"eq.{target['id']}"}, body={"state": "ERROR", "last_checked_at": now(), "last_error": str(exc)[:400], "next_check_at": (datetime.now(timezone.utc) + timedelta(minutes=10)).isoformat()})
        return {"processed": completed, "errors": errors}
