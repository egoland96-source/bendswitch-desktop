import { create } from 'zustand';
import { bridgeService } from '../services/bridge/bridgeService';

export type DnsProviderKey = 'cloudflare' | 'google' | 'quad9' | 'adguard' | 'opendns' | 'local';

export interface DnsProviderInfo {
  id: DnsProviderKey;
  name: string;
  desc: string;
  servers: string[];
}

export const DNS_PROVIDERS_LIST: DnsProviderInfo[] = [
  { id: 'cloudflare', name: 'Cloudflare DNS', desc: '1.1.1.1 — En Hızlı & Gizlilik Odaklı', servers: ['1.1.1.1', '1.0.0.1'] },
  { id: 'google', name: 'Google DNS', desc: '8.8.8.8 — Yüksek Erişilebilirlik & Güvenilir', servers: ['8.8.8.8', '8.8.4.4'] },
  { id: 'quad9', name: 'Quad9 DNS', desc: '9.9.9.9 — Zararlı Yazılım & Oltalama Koruması', servers: ['9.9.9.9', '149.112.112.112'] },
  { id: 'adguard', name: 'AdGuard DNS', desc: '94.140.14.14 — Reklam & Takipçi Filtreleme', servers: ['94.140.14.14', '94.140.15.15'] },
  { id: 'opendns', name: 'OpenDNS', desc: '208.67.222.222 — Cisco Kurumsal Güvenlik', servers: ['208.67.222.222', '208.67.220.220'] },
  { id: 'local', name: 'Sistem / Otomatik (DHCP)', desc: 'İnternet Servis Sağlayıcısı (Varsayılan)', servers: [] },
];

interface DnsStoreState {
  provider: DnsProviderKey;
  currentServers: string[];
  loading: boolean;
  flushing: boolean;
  statusMessage: string | null;
  setProvider: (provider: DnsProviderKey) => Promise<boolean>;
  flushDns: () => Promise<boolean>;
  load: () => Promise<void>;
}

export const useDnsStore = create<DnsStoreState>()((set, get) => ({
  provider: 'cloudflare',
  currentServers: ['1.1.1.1', '1.0.0.1'],
  loading: false,
  flushing: false,
  statusMessage: null,

  load: async () => {
    set({ loading: true });
    try {
      const w: any = typeof window !== 'undefined' ? window : {};
      if (w.knots?.getDnsStatus) {
        const res = await w.knots.getDnsStatus();
        if (res && res.success) {
          set({
            provider: res.provider || 'cloudflare',
            currentServers: res.currentServers || [],
          });
          return;
        }
      }

      // Fallback bridgeService
      const s: any = await (bridgeService as any).getSettings?.();
      const p = s?.dnsProvider || localStorage.getItem('bendswitch:dnsProvider') || 'cloudflare';
      set({ provider: p as DnsProviderKey });
    } catch (err) {
      console.warn('[dnsStore] load error:', err);
    } finally {
      set({ loading: false });
    }
  },

  setProvider: async (provider: DnsProviderKey) => {
    set({ loading: true, statusMessage: null });
    try {
      localStorage.setItem('bendswitch:dnsProvider', provider);
      const w: any = typeof window !== 'undefined' ? window : {};
      if (w.knots?.setDnsProvider) {
        const res = await w.knots.setDnsProvider(provider);
        if (res?.success) {
          set({
            provider,
            currentServers: res.servers || [],
            statusMessage: res.message || 'DNS başarıyla güncellendi.',
          });
          return true;
        }
      }
      set({ provider });
      return true;
    } catch (err: any) {
      set({ statusMessage: err.message || 'DNS güncellenemedi.' });
      return false;
    } finally {
      set({ loading: false });
    }
  },

  flushDns: async () => {
    set({ flushing: true, statusMessage: null });
    try {
      const w: any = typeof window !== 'undefined' ? window : {};
      if (w.knots?.flushDns) {
        const res = await w.knots.flushDns();
        set({ statusMessage: res?.message || 'DNS önbelleği temizlendi.' });
        return !!res?.success;
      }
      return true;
    } catch (err: any) {
      set({ statusMessage: err.message || 'DNS önbelleği temizlenemedi.' });
      return false;
    } finally {
      set({ flushing: false });
    }
  },
}));
