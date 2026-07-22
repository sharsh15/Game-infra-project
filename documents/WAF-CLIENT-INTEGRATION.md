# WAF rules and client integration guide (game backend)

This document describes the **AWS WAF Web ACL** in front of the game backend ALB. Clients (Unity, mobile, tools) must follow these rules or requests will receive **HTTP 403** with an HTML body like:

```html
<center><h1>403 Forbidden</h1></center>
```

That response comes from **WAF/ALB**, not from the Node.js API (the API returns JSON).

---

## Base URL and protocol

| Item | Value |
|------|--------|
| Protocol | **HTTPS** (`https://`) — HTTP redirects to HTTPS |
| Host | `api.testingllp.com` (via Global Accelerator) |
| Path prefix | All game APIs under **`/api/...`** |
| Health check | `GET /api/health` |

Use **`https://api.testingllp.com`** as the API base URL in all clients.

---

## Required headers (every request)

| Header | Required | Example |
|--------|----------|---------|
| `Host` | Yes (usually automatic) | ALB hostname |
| `User-Agent` | **Yes** | `ReignOfMonsters/1.0 (Unity Game Client)` |
| `Content-Type` | Yes for POST/PUT with body | `application/json` |
| `Accept` | Recommended | `application/json` |

**Missing `User-Agent` is blocked** by WAF rule `NoUserAgent_HEADER` (Common Rule Set).  
This affected: `POST /api/matchmaking/{userId}/ticket`.

### Unity example

```csharp
var request = new UnityWebRequest(url, "POST");
request.SetRequestHeader("User-Agent", "ReignOfMonsters/1.0 (Unity Game Client)");
request.SetRequestHeader("Accept", "application/json");
request.SetRequestHeader("Content-Type", "application/json");
```

Apply the same headers on **GET**, **POST**, **PUT**, and **DELETE**.

---

## WAF evaluation order

Rules run top to bottom. First **BLOCK** wins.

```
1. IP Reputation List
2. Common Rule Set (XSS, no User-Agent, LFI/RFI, size limits, …)
3. SQLi Rule Set
4. Known Bad Inputs (Log4Shell, SSRF, …)
5. Rate limit per IP (default: 1000 requests / 5 minutes)
→ Default: ALLOW → backend
```

---

## Rule 1 — Amazon IP Reputation List

| | |
|--|--|
| **Purpose** | Block known bad IPs (botnets, scanners, Tor exits) |
| **Action** | BLOCK |
| **Developer action** | None for normal players. Use residential/mobile networks; avoid VPNs on AWS reputation lists if testing fails |

---

## Rule 2 — AWS Managed Common Rule Set

| | |
|--|--|
| **Purpose** | General web attacks and bad HTTP patterns |
| **Action** | BLOCK (AWS defaults — no custom overrides) |

### Sub-rules that affect game clients

| Sub-rule | What triggers block | Developer guidance |
|----------|---------------------|-------------------|
| **NoUserAgent_HEADER** | No `User-Agent` header | Always set `User-Agent` (see above) |
| **CrossSiteScripting_BODY** | XSS-like patterns in JSON body (`<script>`, `javascript:`, HTML in fields) | Do not send raw HTML in `userName`, `deviceInfo`, chat, etc. Use plain text; escape or strip `<`, `>`, `script` |
| **CrossSiteScripting_QUERYARGUMENTS** | XSS in query string | Sanitize query params |
| **CrossSiteScripting_URIPATH** | XSS in URL path | Use normal API paths only; no encoded attack strings in paths |
| **SizeRestrictions_BODY** | Body too large | Keep JSON payloads reasonable; large uploads use dedicated endpoints if any |
| **GenericLFI_BODY** / **GenericRFI_BODY** | Path traversal / remote file patterns in body | Avoid `../`, `file://`, suspicious strings in JSON |
| **RestrictedExtensions_URIPATH** | Dangerous extensions in URL | Use `/api/...` paths only |
| Others | Protocol / host header anomalies | Use valid HTTP/1.1; correct `Host` |

---

## Rule 3 — AWS Managed SQLi Rule Set

| | |
|--|--|
| **Purpose** | SQL injection in query, body, cookies |
| **Action** | BLOCK |
| **Developer guidance** | Send normal JSON values. Avoid strings that look like SQL: `' OR 1=1--`, `UNION SELECT`, `; DROP TABLE`, etc., in any field (even as joke usernames) |

---

## Rule 4 — AWS Managed Known Bad Inputs Rule Set

| | |
|--|--|
| **Purpose** | Known exploits (Log4Shell, SSRF, Java gadgets, etc.) |
| **Action** | BLOCK |
| **Developer guidance** | Do not put exploit payloads in any field: `${jndi:ldap://...}`, `${env:...}`, `java.lang.Runtime`, internal URLs in user-controlled fields |

---

## Rule 5 — Rate limit per IP

| | |
|--|--|
| **Name** | `RateLimitPerIP` |
| **Limit** | **1000 requests per IP per 5 minutes** (Terraform default `waf_rate_limit`) |
| **Action** | BLOCK when exceeded |
| **Developer guidance** | Avoid tight loops calling the API; batch where possible; backoff on 403 during spikes |

---

## API examples (allowed pattern)

```http
GET /api/health HTTP/1.1
Host: <alb-hostname>
User-Agent: ReignOfMonsters/1.0 (Unity Game Client)
Accept: application/json
```

```http
POST /api/auth/login/{userId} HTTP/1.1
Host: <alb-hostname>
User-Agent: ReignOfMonsters/1.0 (Unity Game Client)
Accept: application/json
Content-Type: application/json

{"userName":"PlayerOne","fcmToken":"...","deviceInfo":"iOS 17"}
```

```http
POST /api/matchmaking/{userId}/ticket HTTP/1.1
Host: <alb-hostname>
User-Agent: ReignOfMonsters/1.0 (Unity Game Client)
Accept: application/json
Content-Type: application/json

{ ... matchmaking JSON ... }
```

---

## Troubleshooting 403 from WAF

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| HTML `403 Forbidden` (not JSON) | WAF block | Check headers/body; see CloudWatch WAF logs |
| Works in browser, fails in Unity | Browser sends `User-Agent`; Unity code path may not | Add `User-Agent` on that code path |
| Only matchmaking POST fails | Historically missing `User-Agent` on that handler | Set header on `UnityWebRequest` for matchmaking |
| Only some users fail | Bad IP reputation or rate limit | Retry; reduce call rate; check VPN |
| After login, 500 JSON | Backend validation (not WAF) | Fix API payload / `userId` / schema |

### WAF logs (ops)

```bash
aws logs tail aws-waf-logs-game-backend-ap-south-1 --follow --region ap-south-1
```

Look for `action: BLOCK` and `terminatingRuleId` / `ruleId` (e.g. `NoUserAgent_HEADER`).

---

## Terraform reference

WAF module: `Devops-harsh/terraform-modules/waf/main.tf`  
India attach: `terraform apply -var="enable_waf_association=true"` in `terraform-India/`

**Current policy:** AWS managed defaults only (no `rule_action_override` for game-specific relaxations). Ops can add COUNT overrides later if needed.

---

## Checklist for Unity / mobile developers

- [ ] Base URL uses `http://` and full path `/api/...`
- [ ] **Every** request includes `User-Agent: ReignOfMonsters/1.0 (Unity Game Client)` (or agreed product string)
- [ ] POST/PUT use `Content-Type: application/json` and valid JSON
- [ ] No HTML or `<script>` in user-editable strings sent to the API
- [ ] No SQL-like or exploit-like test strings in production builds
- [ ] Handle 403 HTML as WAF block, not app error JSON
- [ ] Implement retry/backoff; stay under ~1000 requests per 5 minutes per device IP
