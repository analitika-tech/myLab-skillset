# A reverse proxy for a project

One proxy stack per project serves HTTPS for all the project's sites. It runs on every node, and reaches the applications over a shared overlay network. mylab doesn't provide a proxy on purpose: the cluster owns it, as an ordinary stack.

## The stack

```yaml
# projects/<project>/caddy-stack/compose.yaml
services:
  caddy:
    image: caddy:2.11@sha256:<digest>
    ports:
      - {target: 80, published: 80, mode: host}
      - {target: 443, published: 443, mode: host}
      - {target: 443, published: 443, protocol: udp, mode: host}
    volumes:
      - caddy-data:/data
      - caddy-config:/config
    configs:
      - {source: caddyfile, target: /etc/caddy/Caddyfile}
    networks: [proxy]
    deploy:
      mode: global
      update_config: {parallelism: 1, delay: 10s, order: stop-first}

volumes:
  caddy-data:
  caddy-config:

networks:
  proxy:
    name: proxy          # the applications' stacks join it as external
    driver: overlay

configs:
  caddyfile:
    content: |
      app.internal.example.com {
      	encode zstd gzip
      	reverse_proxy <stack>_<service>:<port>
      }
```

- **`mode: global` with host ports:** each node answers on 80 and 443 itself, so DNS can name every node, and losing one node doesn't take the sites down. `order: stop-first` is needed, as the old and new task can't both hold the host's ports.
- **Upstreams by full name,** `<stack>_<service>`. Caddy resolves them when a request comes, so an upstream that isn't deployed yet answers 502, not an error at startup.
- **A new site:** a block in the Caddyfile, a DNS record for each node, and the VPN access, the way `docs/site/README.md` says. Deploy the proxy again: the config's new content rolls Caddy one node at a time.

## TLS

Choose with `docs/site/README.md`:

1. **Public names, reachable from the internet:** Caddy's automatic HTTPS, with no `tls` line, has a catch with several nodes. Without shared storage, each node asks for its own certificate, and ACME's HTTP challenge must be answered by the node that asked. With DNS naming every node, the validator often reaches another one, and the challenge fails. Use the DNS challenge (2) instead, or give Caddy storage that all nodes share.
2. **Private names, with the DNS at a provider that has an API,** such as Cloudflare: ACME through the DNS challenge. That's a trusted certificate for a name that only the VPN resolves, and nobody imports a CA. Caddy needs a build with the provider's DNS module. Traefik has the providers built in.
3. **Private names, with a private CA:** `tls internal`. A global proxy without shared storage would give each node its own CA, and browsers would warn differently depending on which node answered. Give every node the same root instead:

   ```text
   {
   	skip_install_trust
   	pki {
   		ca local {
   			name "<project> CA"
   			root {
   				format pem_file
   				cert /etc/caddy/root-ca.crt
   				key /run/secrets/caddy_root_ca_key
   			}
   		}
   	}
   }
   ```

   The certificate is a config, with the PEM inline. The key is a secret variable, as a Swarm secret.

### Making a private root CA

```sh
cat > ca.cnf <<'EOF'
[req]
distinguished_name = dn
prompt = no
x509_extensions = v3
[dn]
CN = <project> Root CA
[v3]
basicConstraints = critical,CA:TRUE,pathlen:1
keyUsage = critical,keyCertSign,cRLSign
subjectKeyIdentifier = hash
nameConstraints = critical,permitted;DNS:<internal zone, such as internal.example.com>
EOF
(umask 077; openssl ecparam -name prime256v1 -param_enc named_curve -genkey -noout \
  | openssl pkcs8 -topk8 -nocrypt -out ca.key)
openssl req -new -x509 -key ca.key -config ca.cnf -days 3650 -sha256 -out root-ca.crt
openssl x509 -in root-ca.crt -noout -text | grep -E 'ASN1 OID|Permitted' -A1   # prime256v1, and the zone
labctl variable create CADDY_ROOT_CA_KEY --secret --value-file ca.key --project <project>
rm ca.key
```

- **`-param_enc named_curve`** matters. Some OpenSSL builds, LibreSSL on macOS among them, otherwise write the curve's parameters explicitly, which Go, Caddy and browsers reject.
- **The name constraint** limits the CA to the internal zone, so a stolen key can't sign certificates for other sites.
- **The key:** after it's in mylab, delete the file, or keep a copy where `docs/site/README.md` keeps keys. mylab never shows it again. Commit `root-ca.crt`, which is public, to `projects/<project>/`, and tell people how to trust it on their devices.
- **Test the Caddyfile before deploying,** with the real certificate and key: `docker run --rm -v ...:ro caddy:<version> caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile`.

## Checking the proxy

For each node, then by name:

```sh
curl -sS -o /dev/null -w '%{http_code} %{ssl_verify_result}\n' --cacert root-ca.crt \
  --connect-to <name>:443:<node address>:443 https://<name>/     # 502 is fine before the application exists
curl -sS -o /dev/null -w '%{http_code}\n' https://<name>/        # with the CA trusted, through DNS and the VPN
```

`ssl_verify_result` 0 means the chain verified. With a private CA, `openssl s_client -connect <node>:443 -servername <name>` shows the chain: the intermediate is the node's own, and the root must be the project's.
