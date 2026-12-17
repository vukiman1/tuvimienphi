# Env production

Mọi biến môi trường của backend production nằm trong `prod.enc.env` ở gốc repo, mã hoá bằng [SOPS](https://github.com/getsops/sops) + [age](https://github.com/FiloSottile/age). Sửa file, mở PR vào `dev`, merge — trong vài phút homeserver tự nhận bản mới. Không SSH để sửa `.env`.

## Hai lớp, mỗi giá trị đúng một chỗ

| Lớp               | Chứa                                                    | Ở đâu                                        |
| ----------------- | ------------------------------------------------------- | -------------------------------------------- |
| 0 — bootstrap     | Chỉ thứ cần để mở lớp 1 trên CI: `SOPS_AGE_KEY`         | GitHub environment `vps-sieu-toc-production` |
| 1 — cấu hình prod | Mọi thứ còn lại, kể cả `ZALO_BOT_TOKEN`, `ZALO_CHAT_ID` | `prod.enc.env`                               |

Một giá trị chỉ được nằm trên GitHub khi nó cần để giải mã `prod.enc.env`. Job `workflow-secrets` trong CI chặn mọi `secrets.X` ngoài lớp 0.

`COMPOSE_FILE`, `RELEASE_IMAGE`, `RELEASE_COMMIT` không được nằm trong file: server tự đặt chúng và từ chối bản env có chúng.

## Sửa một giá trị

```bash
sops edit prod.enc.env
```

Lệnh mở bản giải mã trong `$EDITOR`, lưu là mã hoá lại. Rồi mở PR như mọi thay đổi khác. Diff chỉ lộ tên key và các giá trị không bí mật (`unencrypted_regex` trong `.sops.yaml`).

Merge vào `dev` → lần kiểm tra kế tiếp của server (2 phút một lần) thấy file đổi và chạy lại image đang dùng với env mới, không build lại.

Thêm key mới thì thêm cả vào `.env.prod.example`. Server so hai file và **không đụng tới container đang chạy** nếu `prod.enc.env` thiếu key nào mà example có — xoá nhầm một dòng không làm prod mất biến.

## Server làm gì với file này

`homeserver-release` trên homeserver (repo `homeserver-infra`) làm mỗi 2 phút:

1. Tải `prod.enc.env` ở đầu `dev`. Luôn là bản mới nhất, kể cả khi đang ghim một image cũ — rollback code dùng env mới nhất.
2. Giải mã bằng khoá age riêng của server, kiểm tra đủ key của `.env.prod.example` ở đúng commit của image, ghi thành `.env` (quyền `600`) cùng `RELEASE_IMAGE` và `RELEASE_COMMIT`.
3. `docker compose up -d` (chạy `migrate` trước `backend` và `worker`) rồi chờ mọi container healthy. Hỏng thì `.env`, compose cũ và container cũ được trả lại, tin Zalo báo lỗi.

Không giải mã được (khoá server chưa có trong `.sops.yaml`, hoặc chưa `sops updatekeys`) thì bản đó bị ghi là hỏng; `make releases` trong `homeserver-infra` cho thấy lỗi. Không có tin Zalo vì token nằm trong chính file đó.

## Frontend và dashboard trên Cloudflare Workers

Từ 2026-11-16 frontend và dashboard chạy trên Cloudflare Workers (static assets), không còn trên Vercel. Workflow `Deploy Web Apps` chạy sau khi `Push to dev` xanh (hoặc chạy tay cho một commit trên `dev`), build và prerender trên GitHub Actions, rồi `wrangler deploy` hai Worker:

- `xemtuvimienphi.top` → Worker `tuvimienphi-frontend`.
- `dashboard.xemtuvimienphi.top` → Worker `tuvimienphi-dashboard`.
- `www.xemtuvimienphi.top` được redirect rule của Cloudflare chuyển 301 về apex.

Workers Custom Domains do `routes` với `custom_domain: true` trong `wrangler.jsonc` quản (workflow `Deploy Web Apps` đặt lại mỗi lần deploy). `workers_dev` tắt nên bản production không có địa chỉ `*.workers.dev`; `preview_urls` bật cho preview PR (xem dưới).

DNS (`www`, Resend, TXT…; bản ghi apex và `dashboard` do Worker custom domain giữ, `api` do `homeserver-infra` giữ), redirect rule `www` → apex và zone settings do Terraform quản trong `infra/cloudflare` — đổi các thứ này bằng PR vào `dev`, không bấm tay trên dashboard. Xem `infra/cloudflare/README.md`. Terraform **không** đụng tới Workers Custom Domains (để tránh hai nơi cùng quản một route).

Job cuối `notify Zalo` gửi một tin gộp cả hai app, báo cả thành công lẫn thất bại, kèm số trang đã prerender; token Zalo lấy từ `prod.enc.env`, Zalo lỗi cũng không làm workflow đỏ. Workflow này không chờ backend, nên prerender có thể gặp lúc homeserver đang khởi động lại backend: mỗi lời gọi API trả 5xx hoặc lỗi mạng được thử lại sau 5, 10, 20, 40, 60 giây (`apps/frontend/tools/retry-transient.mjs`) trước khi tính là hỏng.

- `apps/frontend/wrangler.jsonc`: thư mục `dist` là static assets; đường dẫn không có file thì Worker trả `spa-shell.html`.
- `apps/frontend/worker/index.ts`: chuyển `/api/*` sang `https://api.xemtuvimienphi.top`.
- `apps/dashboard/wrangler.jsonc` + `worker/index.ts`: như frontend, thêm chuyển `/` sang `/admin` và trả `index.html` cho mọi đường dẫn khác.
- `public/_headers` của cả hai app: cache `immutable` cho `/assets/*`.

Token nằm trong `cloudflare.enc.env`, tách khỏi `prod.enc.env` để server không đọc được:

| Key                     | Lấy ở đâu                                                    |
| ----------------------- | ------------------------------------------------------------ |
| `CLOUDFLARE_API_TOKEN`  | My Profile → API Tokens → template "Edit Cloudflare Workers" |
| `CLOUDFLARE_ACCOUNT_ID` | Dashboard → Workers & Pages → Account ID (cột phải)          |

```bash
sops edit cloudflare.enc.env
```

## Theo dõi uptime từ ngoài homeserver

Homeserver chết thì nó không tự báo được. Worker `tuvimienphi-uptime` (`apps/uptime-monitor`) chạy trên Cloudflare bằng Cron Trigger, 5 phút một lần:

- `GET https://api.xemtuvimienphi.top/health/readiness`, timeout 10 s. Không phải 2xx, quá giờ hoặc lỗi mạng đều tính là hỏng.
- Chỉ báo khi trạng thái đổi: hỏng **2 lần liên tiếp** mới gửi tin "không phản hồi" (lỗi + giờ Việt Nam bắt đầu hỏng), sống lại thì gửi một tin "đã hoạt động lại" kèm thời gian gián đoạn. Hỏng mãi hay sống mãi thì im lặng.
- Trạng thái lần trước (kèm thời điểm, số lần hỏng liên tiếp) nằm trong Workers KV, binding `UPTIME_STATE`.
- `ZALO_BOT_TOKEN`, `ZALO_CHAT_ID` là Worker secret, lấy từ `prod.enc.env` — cùng giá trị server dùng. Workflow `Deploy Uptime Monitor` giải mã `cloudflare.enc.env` + `prod.enc.env`, chạy `wrangler deploy` rồi `wrangler secret put` qua stdin. Workflow chạy khi `dev` có thay đổi trong `apps/uptime-monitor/**`, chính workflow, `prod.enc.env` hoặc `cloudflare.enc.env` — đổi token Zalo thì Worker tự nhận bản mới — hoặc chạy tay.

Làm một lần trước lần deploy đầu tiên: tạo KV namespace rồi thay `replace-with-kv-id` trong `apps/uptime-monitor/wrangler.jsonc` bằng id vừa nhận. Workflow dừng với lỗi nếu id vẫn là placeholder.

```bash
cd apps/uptime-monitor && npx wrangler@4.162.0 kv namespace create UPTIME_STATE
```

## Preview cho PR

Mỗi PR vào `dev` (từ nhánh trong repo, trừ PR của Dependabot) có sửa frontend, dashboard, `packages/` hoặc file dependency và cấu hình chung (danh sách `paths` trong `pr-preview.yml`) chạy workflow `PR Preview`: build như production, rồi `wrangler versions upload --preview-alias pr-<số>` cho cả hai app, không đụng bản production. Bot comment link `https://pr-<số>-tuvimienphi-frontend.anvuit734.workers.dev` và bản dashboard vào PR. `robots.txt` của preview là `Disallow: /`.

Preview gọi API production (đọc là dữ liệu thật, ghi là ghi thật) và không đăng nhập được trên `workers.dev`.

Job dùng environment `cloudflare-preview`, không phải `vps-sieu-toc-production`: secret `SOPS_AGE_KEY` ở đó là một khoá age riêng chỉ mở được `cloudflare-preview.enc.env`, trong đó là token Cloudflare chỉ có quyền Workers Scripts. Code trong PR vì vậy không đọc được secret production.

## Khoá

| Khoá    | Nửa bí mật ở đâu                                                                                                                | Dùng cho    |
| ------- | ------------------------------------------------------------------------------------------------------------------------------- | ----------- |
| Cá nhân | macOS: `~/Library/Application Support/sops/age/keys.txt`, Linux: `~/.config/sops/age/keys.txt` + một bản trong password manager | `sops edit` |
| CI      | Secret `SOPS_AGE_KEY` của environment `vps-sieu-toc-production`                                                                 | Job deploy  |
| Server  | `RELEASE_AGE_KEY` trong `secrets/prod.sops.yaml` của `homeserver-infra`, cài thành `/etc/homeserver/release-age.key`            | Homeserver  |

Mất cả hai là mất file — bản trong password manager là bản dự phòng duy nhất.

Thay khoá CI:

1. `age-keygen -o ci.key`
2. Thay public key thứ hai trong `.sops.yaml` bằng kết quả của `age-keygen -y ci.key`.
3. `sops updatekeys prod.enc.env`
4. `gh secret set SOPS_AGE_KEY --env vps-sieu-toc-production < ci.key && rm ci.key`
5. Mở PR với `.sops.yaml` và `prod.enc.env`.

Thêm một người được sửa: thêm public key của họ vào `.sops.yaml`, chạy `sops updatekeys prod.enc.env`, mở PR.

Khoá server là public key thứ ba của `prod.enc.env` trong `.sops.yaml`. Thay nó: tạo khoá mới trong `homeserver-infra` (`RELEASE_AGE_KEY`), thay public key ở đây, `sops updatekeys prod.enc.env`, merge, rồi `make deploy` bên `homeserver-infra`.

## Cloudflare AI Gateway

Khi bật, mọi lời gọi AI của backend (sinh luận giải, liệt kê model trong dashboard) tới cả ba provider Gemini, OpenAI và Anthropic đi qua gateway `tuvimienphi` của Cloudflare thay vì gọi thẳng nhà cung cấp. Gateway ghi lại từng request: log, độ trễ, số token và chi phí ước tính mỗi lần gọi, xem ở Dashboard → AI → AI Gateway → `tuvimienphi` → Logs, lọc theo cột Provider (`google-ai-studio`, `openai`, `anthropic`). Key của từng provider vẫn lấy từ dashboard admin như cũ, gateway chỉ đứng giữa.

| Key                   | Giá trị                                                                               |
| --------------------- | ------------------------------------------------------------------------------------- |
| `AI_GATEWAY_BASE_URL` | Gốc của gateway: `https://gateway.ai.cloudflare.com/v1/<account_id>/tuvimienphi`      |
| `AI_GATEWAY_TOKEN`    | Token của gateway (gateway bật authentication), gửi qua header `cf-aig-authorization` |

`AI_GATEWAY_BASE_URL` chỉ là gốc gateway, không kèm provider và không có `/` ở cuối. Backend tự nối đoạn của từng provider:

| Provider  | URL backend gọi                          |
| --------- | ---------------------------------------- |
| Gemini    | `<AI_GATEWAY_BASE_URL>/google-ai-studio` |
| OpenAI    | `<AI_GATEWAY_BASE_URL>/openai`           |
| Anthropic | `<AI_GATEWAY_BASE_URL>/anthropic`        |

Giá trị cũ kết thúc bằng `/google-ai-studio`, `/openai`, `/anthropic` hoặc `/` bị từ chối lúc khởi động (log ghi rõ phải dùng gốc gateway), để không sinh ra URL kiểu `/google-ai-studio/google-ai-studio`.

Bật: `sops edit prod.enc.env`, điền cả hai key, mở PR vào `dev`, merge. Chỉ điền một trong hai, hoặc base URL sai dạng, thì backend và worker không khởi động được. Migration không đọc hai key này nên vẫn qua, rồi backend không healthy: server trả lại env và container cũ, báo lỗi qua Zalo, và chờ một bản env đã sửa.

Tắt / rollback: để trống cả hai giá trị (`AI_GATEWAY_BASE_URL=`, `AI_GATEWAY_TOKEN=`) rồi merge. Backend gọi thẳng các provider như trước. Đừng xoá hẳn dòng: hai key nằm trong `.env.prod.example` nên server từ chối `prod.enc.env` thiếu chúng.

## Lưu ý

- **`POSTGRES_PASSWORD`**: đổi trong file không đổi mật khẩu của database đang chạy — Postgres chỉ đọc biến này lúc khởi tạo volume. Chạy `ALTER USER ... PASSWORD ...` trước, rồi mới sửa file.
- Biến `VITE_*` của frontend và dashboard nằm trong workflow `Deploy Web Apps`, không ở đây.
