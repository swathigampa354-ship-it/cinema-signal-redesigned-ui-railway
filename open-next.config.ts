import { defineCloudflareConfig } from '@opennextjs/cloudflare';

export default defineCloudflareConfig({
  default: { incrementalCache: 'dummy' },
});
