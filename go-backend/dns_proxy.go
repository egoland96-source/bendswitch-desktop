// dns_proxy.go — Yerel DoH DNS proxy (127.0.0.1:53).
//
// Amaç: ISS DNS zehirlemesini (örn. Roblox için 195.175.254.2 sinkhole) aşmak.
// Sistem DNS'i bu proxy'ye yönlendirilir; proxy her sorguyu şifreli DoH
// (AdGuard -> Cloudflare Security) üzerinden çözer ve gerçek IP'yi döndürür.
// DoH HTTPS/443 kullandığı için ISS'in UDP 53 engeline takılmaz.
//
// Tasarım: ham DNS wire paketi olduğu gibi DoH'a POST edilir (QueryWithFallback),
// dönen ham yanıt istemciye aynen iletilir. Böylece A/AAAA/CNAME ve tüm kayıt
// türleri doğru işlenir. Yanıt ID'si sorguyla eşleşir; cache isabetinde ID yeniden yazılır.
package main

import (
	"context"
	"encoding/binary"
	"fmt"
	"io"
	"net"
	"os"
	"strconv"
	"sync"
	"time"

	"knots-go-backend/pkg/dns"

	"golang.org/x/net/dns/dnsmessage"
)

const dnsProxyAddr = "127.0.0.1:53"

type dnsCacheEntry struct {
	wire    []byte
	expires time.Time
}

var (
	dnsCacheMu sync.Mutex
	dnsCache   = make(map[string]dnsCacheEntry)
)

// StartDNSProxy, UDP ve TCP 53'ü dinler. Başarılıysa stdout'a DNS_PROXY_READY,
// port doluysa DNS_PROXY_FAILED yazar (Electron buna göre sistem DNS'ini değiştirir).
func StartDNSProxy() {
	udpAddr, err := net.ResolveUDPAddr("udp", dnsProxyAddr)
	if err != nil {
		fmt.Fprintf(os.Stderr, "[dns-proxy] adres çözümlenemedi: %v\n", err)
		fmt.Println("DNS_PROXY_FAILED")
		return
	}
	udpConn, err := net.ListenUDP("udp", udpAddr)
	if err != nil {
		fmt.Fprintf(os.Stderr, "[dns-proxy] UDP 53 dinlenemedi (port dolu olabilir): %v\n", err)
		fmt.Println("DNS_PROXY_FAILED")
		return
	}
	tcpLn, err := net.Listen("tcp", dnsProxyAddr)
	if err != nil {
		udpConn.Close()
		fmt.Fprintf(os.Stderr, "[dns-proxy] TCP 53 dinlenemedi: %v\n", err)
		fmt.Println("DNS_PROXY_FAILED")
		return
	}

	fmt.Fprintf(os.Stderr, "[dns-proxy] %s dinleniyor (DoH: AdGuard -> Cloudflare Security)\n", dnsProxyAddr)
	fmt.Println("DNS_PROXY_READY")

	go serveDNSUDP(udpConn)
	go serveDNSTCP(tcpLn)
}

func serveDNSUDP(conn *net.UDPConn) {
	buf := make([]byte, 4096)
	for {
		n, addr, err := conn.ReadFromUDP(buf)
		if err != nil {
			if ne, ok := err.(net.Error); ok && ne.Timeout() {
				continue
			}
			fmt.Fprintf(os.Stderr, "[dns-proxy] UDP okuma hata: %v\n", err)
			continue
		}
		query := make([]byte, n)
		copy(query, buf[:n])
		go func(q []byte, a *net.UDPAddr) {
			resp := handleDNSQuery(q)
			if _, err := conn.WriteToUDP(resp, a); err != nil {
				fmt.Fprintf(os.Stderr, "[dns-proxy] UDP yanıt hata: %v\n", err)
			}
		}(query, addr)
	}
}

func serveDNSTCP(ln net.Listener) {
	for {
		c, err := ln.Accept()
		if err != nil {
			fmt.Fprintf(os.Stderr, "[dns-proxy] TCP accept hata: %v\n", err)
			continue
		}
		go func(c net.Conn) {
			defer c.Close()
			_ = c.SetDeadline(time.Now().Add(10 * time.Second))
			var lenBuf [2]byte
			if _, err := io.ReadFull(c, lenBuf[:]); err != nil {
				return
			}
			l := binary.BigEndian.Uint16(lenBuf[:])
			if l == 0 || l > 4096 {
				return
			}
			q := make([]byte, l)
			if _, err := io.ReadFull(c, q); err != nil {
				return
			}
			resp := handleDNSQuery(q)
			out := make([]byte, 2+len(resp))
			binary.BigEndian.PutUint16(out[:2], uint16(len(resp)))
			copy(out[2:], resp)
			_, _ = c.Write(out)
		}(c)
	}
}

// handleDNSQuery, sorguyu cache'ten veya DoH'dan çözer; hata durumunda SERVFAIL döner.
func handleDNSQuery(query []byte) []byte {
	if len(query) < 12 {
		return dnsServfail(query)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	resp, err := resolveDNSWire(ctx, query)
	if err != nil || len(resp) < 12 {
		return dnsServfail(query)
	}
	return resp
}

// resolveDNSWire, cache anahtarını sorudan üretir; taze yanıtı DoH'dan alır ve
// TTL'e göre cache'ler. Cache isabetinde yanıt ID'si yeni sorgunun ID'sine yazılır.
func resolveDNSWire(ctx context.Context, query []byte) ([]byte, error) {
	key, ok := dnsCacheKey(query)
	qID := binary.BigEndian.Uint16(query[:2])

	if ok {
		dnsCacheMu.Lock()
		entry, found := dnsCache[key]
		dnsCacheMu.Unlock()
		if found && time.Now().Before(entry.expires) {
			out := make([]byte, len(entry.wire))
			copy(out, entry.wire)
			binary.BigEndian.PutUint16(out[:2], qID)
			return out, nil
		}
	}

	resp, err := dns.QueryWithFallback(ctx, query)
	if err != nil {
		return nil, err
	}

	if ok {
		ttl := dnsMinTTL(resp)
		// TTL'i 30sn-300sn arasına sıkıştır; cevapsız (NXDOMAIN) yanıtlar kısa cache'lenir.
		if ttl < 30 {
			ttl = 30
		}
		if ttl > 300 {
			ttl = 300
		}
		stored := make([]byte, len(resp))
		copy(stored, resp)
		dnsCacheMu.Lock()
		dnsCache[key] = dnsCacheEntry{wire: stored, expires: time.Now().Add(time.Duration(ttl) * time.Second)}
		// Basit boyut sınırı: cache 4096 girişi aşarsa temizle.
		if len(dnsCache) > 4096 {
			dnsCache = make(map[string]dnsCacheEntry)
		}
		dnsCacheMu.Unlock()
	}
	return resp, nil
}

func dnsCacheKey(query []byte) (string, bool) {
	var p dnsmessage.Parser
	if _, err := p.Start(query); err != nil {
		return "", false
	}
	q, err := p.Question()
	if err != nil {
		return "", false
	}
	return q.Name.String() + "|" + strconv.Itoa(int(q.Type)) + "|" + strconv.Itoa(int(q.Class)), true
}

func dnsMinTTL(resp []byte) uint32 {
	var min uint32 = 300
	var p dnsmessage.Parser
	if _, err := p.Start(resp); err != nil {
		return min
	}
	if err := p.SkipAllQuestions(); err != nil {
		return min
	}
	for {
		hdr, err := p.AnswerHeader()
		if err != nil {
			break
		}
		if hdr.TTL < min {
			min = hdr.TTL
		}
		if err := p.SkipAnswer(); err != nil {
			break
		}
	}
	return min
}

// dnsServfail, sorguyu SERVFAIL (RCODE=2) yanıtına çevirir; istemci tekrar dener.
func dnsServfail(query []byte) []byte {
	out := make([]byte, len(query))
	copy(out, query)
	if len(out) >= 4 {
		out[2] |= 0x80 // QR = response
		out[3] = (out[3] & 0xF0) | 0x02 // RCODE = SERVFAIL
		// Yanıt/authority/additional sayılarını sıfırla (sorguda zaten 0).
		binary.BigEndian.PutUint16(out[6:8], 0)
		binary.BigEndian.PutUint16(out[8:10], 0)
		binary.BigEndian.PutUint16(out[10:12], 0)
	}
	return out
}