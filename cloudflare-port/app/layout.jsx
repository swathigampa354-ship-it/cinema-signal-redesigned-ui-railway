import './globals.css';
import { ClerkProvider } from '@clerk/nextjs';
export const metadata = {title: 'Cinema Signal — your next great seat', description: 'Save movie ticket preferences and be ready for supported cinema alerts.'};
export default function RootLayout({ children }) {return <ClerkProvider><html lang="en"><body>{children}</body></html></ClerkProvider>}
