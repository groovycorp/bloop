# แผนรื้อ bloop

ร่าง 2026-12-20 บน branch `feat/modes` · ยังไม่ได้ลงมือ รอตัดสินคำถามท้ายไฟล์ก่อน

## ปัญหาที่เจอ กับต้นเหตุจริง

| # | ปัญหา | ต้นเหตุในโค้ดตอนนี้ |
| --- | --- | --- |
| 1 | ช้า ต้อง approve และ sign หลายรอบ | ใน `supervised` issue หนึ่งหยุดรอคนได้ถึง 6 จุด: ยืนยัน restate, approve plan, push + draft PR, mark ready, push branch ที่ sync แล้ว, merge แล้วยังมี protected path กับ contract ที่เปลี่ยนแบบ breaking อีก ส่วน `trustLevel` ที่จะลดจุดพวกนี้ต้องสะสม landing อย่างน้อย 5 ครั้งใน 30 วัน project เล็กจึงแทบไม่มีวันขึ้นไปถึง |
| 2 | project เล็กอยากได้ architecture แล้วให้สร้างจนจบ review ไม่ต้องเข้มมาก | `brainrot` ตัด approval ออกก็จริง แต่ยังรัน review lens ครบทุกตัว รัน approver และ fuzz เหมือน project ใหญ่ ไม่มีระดับไหนที่ "พิธีเบา" จริง ๆ |
| 3 | อยากให้ setup เป็นราย project แทน global | ติดตั้งแบบ user scope เลยกิน token ราว 2,971 ทุก session ในทุก repo (`claude plugin details bloop@bloop`) และ 32 skill โผล่ในทุก project แม้ repo นั้นไม่ได้ใช้ bloop |
| 4 | plugin เปิด issue เรื่องตัวเองลงใน project | ขั้นบันไดของ `retro` มีแค่ architecture > lint/test > skill > human ไม่มีขั้น "ต้องแก้ที่ bloop" ปัญหาของ plugin เลยลงไปอยู่ใน `.bloop/issues/` ของ project ตัวอย่างคือ 6 issue จาก mocha ที่ตอนนี้ค้างอยู่ใน `.bloop/` ของ repo นี้ (`work-reuses-merged-branch`, `review-verdict-word`, `approved-merge-refused-by-session-check` ฯลฯ) |
| 5 | อื่น ๆ | ตัวขับมี 4 ตัวที่ทับกัน (`auto`, `autopilot`, `bypass`, `brainrot`) บวกปุ่มอีก 2 อัน (`trustLevel`, `mode`) คนต้องจำว่าอะไรชนะอะไร ส่วน skill ภายในอย่าง `write-spec`, `slice-plan`, `evidence-pack` ก็โผล่ให้เรียกตรง ๆ ได้ทั้งที่ไม่ควร และ copy ที่ติดตั้งอยู่ยังเป็นรุ่นเก่า (ยังชื่อ `brainrod`) |

## สิ่งที่ไม่รื้อ

ทุก mode ยังต้องผ่านข้อนี้เสมอ เพราะเป็นแกนที่ทำให้ bloop ต่างจากการปล่อย agent เขียนเอง

* gate (`checks.sh`) รันทุก slice และก่อน merge ทุกครั้ง
* production, deploy, rollback, credential และ permission รอคนเสมอ
* ทุกคำตอบที่ระบบตอบแทนคนต้องถูกบันทึกว่าใครหรืออะไรเป็นคนตอบ
* agent เปลี่ยน mode ให้ตัวเองไม่ได้

## A. ติดตั้งแบบ npm แล้วเลือก mode

### คำสั่ง

```bash
npx @groovycorp/bloop init
```

ถามแค่ข้อเดียวว่าจะเอา mode ไหน ใช้ลูกศรเลือก มีคำอธิบายบรรทัดเดียวใต้แต่ละตัว

```
? เลือก mode ของ project นี้
❯ lite      สร้างจนจบเอง คุณดูแค่ตอนวาง architecture
  standard  คุณ sign ครั้งเดียวต่อ issue งานเสี่ยงสูงรอคุณก่อน merge
  strict    คุณ sign ทุกด่าน เหมาะกับระบบเงินและ auth
```

ถ้าอยากข้ามคำถามก็ใส่ `--mode` ไปเลย เช่น `npx @groovycorp/bloop init --mode lite`

### สิ่งที่ `init` เขียนลง repo

| ไฟล์ | สิ่งที่เขียน |
| --- | --- |
| `.claude/settings.json` | merge เพิ่ม `extraKnownMarketplaces.bloop` (`{"source": {"source": "github", "repo": "groovycorp/bloop"}, "autoUpdate": true}`) กับ `enabledPlugins["bloop@bloop"]: true` โดยไม่แตะ key อื่น |
| `.bloop/config.json` | `{"mode": "<ที่เลือก>"}` พร้อมค่า default ของ mode นั้น |
| `.gitignore` | บรรทัดที่ bloop ต้องใช้ |

พอเขียนเสร็จ ถ้าเครื่องมี `claude` อยู่ใน PATH ก็รัน `claude plugin install bloop@bloop --scope project` ให้เลย ถ้าไม่มีก็พิมพ์บอกว่าขั้นต่อไปคือเปิด Claude Code แล้วพิมพ์ `/bloop:init`

รูปแบบ key ทั้งสองตัวเช็กแล้วจาก `~/.claude/settings.json` ในเครื่องนี้ ส่วนที่ยังไม่ได้ยืนยันคือ เพื่อนร่วมทีมที่ clone repo ไปจะได้ prompt ให้ติดตั้งเองตอนเปิด Claude Code หรือเปล่า

### คำสั่งอื่นของ npm package

| คำสั่ง | ทำอะไร |
| --- | --- |
| `npx @groovycorp/bloop mode <lite\|standard\|strict>` | เปลี่ยน mode คำสั่งนี้รันจาก terminal ของคน เลยนับเป็นลายเซ็นของคนได้เลยโดยไม่ต้อง `/bloop:sign` |
| `npx @groovycorp/bloop doctor` | ตัวเดียวกับ `bin/doctor` เช็กว่าติดตั้งซ้ำทั้ง user และ project scope ไหม และ plugin เก่ากว่า `main` หรือเปล่า |
| `npx @groovycorp/bloop remove` | เอา key ของ bloop ออกจาก `.claude/settings.json` แต่เก็บ `.bloop/` ไว้ |

npm package มีแค่ตัวติดตั้ง ส่วนตัว plugin ยังโหลดจาก GitHub marketplace เหมือนเดิม จะได้ไม่ต้องดูแลสองที่ ส่วนจะ pin version ต่อ project ผ่าน marketplace source ได้ไหม ยังต้องเช็ก

### mode ต่างกันตั้งแต่ตอนติดตั้ง guardrail

| | `lite` | `standard` | `strict` |
| --- | --- | --- | --- |
| lint, typecheck, unit test, `checks.sh` | ✓ | ✓ | ✓ |
| **ใหม่** code ซ้ำ (`jscpd`) | ✓ | ✓ | ✓ |
| **ใหม่** dependency ที่ไม่ได้ใช้หรือซ้ำ (TS: `knip` + `pnpm dedupe --check` · Go: `go mod tidy -diff` · Python: `deptry`) | ✓ | ✓ | ✓ |
| import วนกัน (rule `no-circular` ของ `dependency-cruiser`) | ✓ | ✓ | ✓ |
| rule กั้น layer ใน `dependency-cruiser`, protected paths hook | | ✓ | ✓ |
| secret scan (`gitleaks`), pre-commit (`lefthook`), commitlint | | ✓ | ✓ |
| fuzz, storybook, `/bloop:serve` | | | ✓ |

ตอนนี้ bloop ไม่มีตัวตรวจ code ซ้ำกับ dependency ที่ไม่ได้ใช้เลย มีแค่ rule `no-circular` กับ `pnpm audit` ใน CI สองบรรทัดที่เขียนว่าใหม่ดูรายละเอียดในข้อ E

หลักคือ **review ยิ่งเบา gate ยิ่งต้องหนัก** `lite` ตัด reviewer ออกเกือบหมด ตัวตรวจที่เครื่องรันได้เลยต้องอยู่ครบ ตัดได้แค่ของที่ต้องตั้งค่าเยอะหรือไม่เกี่ยวกับคุณภาพ code อย่าง rule กั้น layer, commitlint และ fuzz ส่วน flag กับ version ขั้นต่ำของแต่ละ tool ต้องเช็กกับ docs ตอนลงมือ

## B. workflow ของแต่ละ mode

ทั้งสาม mode เดินผ่าน 6 กล่องเหมือนกัน สิ่งที่ต่างคือจุดที่หยุดรอคนกับความหนาของ review ด้านล่างเขียนเป็นลำดับที่เกิดขึ้นจริง ส่วนบรรทัดที่มี ✋ คือจุดที่รอคุณ

### `lite` · สร้างจนจบเอง

เหมาะกับ project เล็ก prototype หรืองานคนเดียว

1. `npx @groovycorp/bloop init --mode lite`
2. **กล่อง 1 Architecting** · `/bloop:init` สัมภาษณ์สั้น ๆ เรื่องธุรกิจกับ stack แล้วร่าง `ARCHITECTURE.md` รายการ FR โครง codebase และ contract
3. ✋ **ดู architecture ครั้งเดียว** ตอบ ok หรือสั่งแก้ใน chat นี่คือจุดเดียวที่คุณต้องดูทั้ง project
4. `/bloop:auto --all` แล้ววนทุก FR ตามนี้
   1. **กล่อง 2 Issue/Story/Task** · เปิด issue จาก FR แล้วเขียน restate เอง ไม่มีใคร sign
   2. **กล่อง 3 Planning** · แบ่ง slice เอง ไม่มีใคร sign
   3. **กล่อง 4 Build** · ทำทีละ slice ทุก slice ต้องผ่าน gate แล้ว push และเปิด PR เลย
   4. **กล่อง 5 Review** · `reviewer-code` ตัวเดียว เพิ่ม `reviewer-security` เฉพาะงานที่แตะ auth หรือเงิน ไม่มี approver
   5. **กล่อง 6 Deliver** · พอ gate เขียวและ review ผ่านก็ merge เอง งาน `RISK: high` แค่แจ้งไว้ในรายงาน retro เก็บแค่ตัวเลข
5. จบด้วยรายงานว่า merge อะไรไปแล้ว งานไหนเสี่ยงสูง และอะไรที่ค้าง

ยังหยุดรอคุณเมื่อ: ต้องการข้อมูลที่เดาไม่ได้, แตะ production หรือ credential, หรือแก้เกิน `maxRounds` แล้ว gate ยังแดง

### `standard` · sign ครั้งเดียวต่อ issue

เหมาะกับงานทีมทั่วไป

1. `npx @groovycorp/bloop init --mode standard`
2. **กล่อง 1 Architecting** · `/bloop:init` สัมภาษณ์เต็ม แล้วติดตั้ง guardrail ชุด standard
3. ✋ **approve architecture กับ contract** ครั้งเดียวต่อ project
4. `/bloop:backlog` เสนอ issue จาก FR ทั้งหมด ✋ **approve รายการ issue** ทีเดียวทั้งชุด
5. ต่อ issue
   1. **กล่อง 2 + 3** · เขียน **brief** ฉบับเดียวที่รวม restate กับ plan ไว้ด้วยกัน คือทำอะไร ไม่ทำอะไร แบ่ง slice ยังไง ความเสี่ยงระดับไหน และ protected path ไหนจะถูกแก้
   2. ✋ **sign brief** ด้วย `/bloop:sign <id> go` หรือ sign ทุกใบที่รออยู่ทีเดียวด้วย `/bloop:sign --all go` การ sign นี้อนุญาต protected path ที่ brief ระบุไว้ด้วย เลยไม่ต้องหยุดถามอีกตอน build
   3. **กล่อง 4 Build** · ทำทีละ slice ผ่าน gate แล้ว push และเปิด PR เอง
   4. **กล่อง 5 Review** · lens ตามที่ `plan-route` เลือก แล้ว approver ตัดสิน
   5. **กล่อง 6 Deliver** · ถ้า `RISK` เป็น low หรือ medium และ approver ผ่าน ก็ merge เอง ส่วน `RISK: high` หรือ approver escalate ✋ **รอ `/bloop:sign <id> merge`** แล้วจึงตามด้วย watch กับ retro เต็ม

ยังหยุดรอคุณเมื่อ: contract เปลี่ยนแบบ breaking ทั้งที่ brief ไม่ได้บอกไว้, งานแก้ protected path นอก brief, หรือเจอทุกกรณีที่ `lite` หยุด

### `strict` · sign ทุกด่าน

เหมาะกับระบบเงิน auth หรือของที่พังแล้วแพง พฤติกรรมเหมือน `supervised` วันนี้ ยกเว้นคำถามเรื่อง git ที่ตัดออกแล้ว

1. `npx @groovycorp/bloop init --mode strict`
2. **กล่อง 1 Architecting** · เหมือน `standard` แต่ติดตั้ง guardrail ครบชุด รวม fuzz และ storybook ✋ **approve architecture กับ contract**
3. ต่อ issue
   1. **กล่อง 2 Issue/Story/Task** · ✋ **sign restate**
   2. **กล่อง 3 Planning** · ✋ **sign plan**
   3. **กล่อง 4 Build** · ✋ **sign protected path ทีละไฟล์** ด้วย `/bloop:sign <id> write <path>`
   4. **กล่อง 5 Review** · lens ครบตาม `plan-route` approver และ fuzz หลัง merge
   5. **กล่อง 6 Deliver** · ✋ **sign merge ทุกครั้ง** ไม่ว่าความเสี่ยงระดับไหน แล้วตามด้วย watch retro เต็ม และ fuzz

### เทียบจุดที่รอคุณ

| ด่าน | `lite` | `standard` | `strict` |
| --- | --- | --- | --- |
| architecture + contract (ครั้งเดียวต่อ project) | ✋ | ✋ | ✋ |
| รายการ issue จาก FR | | ✋ ทีเดียวทั้งชุด | ✋ |
| restate | | ✋ รวมเป็น brief | ✋ |
| plan | | (อยู่ใน brief) | ✋ |
| protected path | | (อยู่ใน brief) | ✋ ทีละไฟล์ |
| push, PR, mark ready | | | |
| merge low/medium | | | ✋ |
| merge high หรือ escalate | แจ้งเฉย ๆ | ✋ | ✋ |
| production, deploy, credential | ✋ | ✋ | ✋ |
| **รวมต่อ issue (ไม่นับ production)** | **0** | **1** (+1 ถ้าเสี่ยงสูง) | **3** + จำนวน protected path |

ค่า default ของ `loop` ต่างกันตาม mode ด้วย

| key | `lite` | `standard` | `strict` |
| --- | --- | --- | --- |
| `maxRounds` | 5 | 3 | 3 |
| `autoBudget` | ไม่จำกัด | 12 | 12 |
| `concurrency` | 1 | 2 | 2 |

### mode เก่าแปลงเป็นอะไร

`npx @groovycorp/bloop doctor` แปลง config เก่าให้

| เดิม | ใหม่ |
| --- | --- |
| `trustLevel: supervised` | `strict` |
| `trustLevel: trusted` หรือ `autonomous` | `standard` |
| `mode: brainrot` | `lite` |
| `/bloop:bypass`, `/bloop:autopilot --bypass` | `/bloop:auto` บน `lite` |

`bin/trust` ยังอยู่ แต่เปลี่ยนจากด่านกั้นเป็นคำแนะนำ เช่น "สองเดือนนี้ revert ต่ำ ลองขยับจาก `strict` เป็น `standard` ไหม"

## C. แยกปัญหาของ bloop ออกจากปัญหาของ project

* เพิ่มคำถามเดียวใน `retro`, `debug` และ `watch` ก่อนเปิด issue: **จุดที่ต้องแก้อยู่ใน repo นี้ หรืออยู่ใน plugin**
* ถ้าอยู่ใน plugin ให้เขียนลง `.bloop/upstream/<id>.md` แทน `.bloop/issues/` และ `bin/job` ไม่นับไฟล์พวกนี้เป็นงานของ project
* `npx @groovycorp/bloop doctor --upstream` แสดงรายการ แล้วร่าง GitHub issue ไปที่ `groovycorp/bloop` ให้ ส่งจริงก็ต่อเมื่อคนตอบ yes เท่านั้น
* 6 issue ที่ค้างใน `.bloop/` ของ repo นี้ให้ย้ายไปเป็น GitHub issue ของ bloop หรือแก้ตรงนี้เลย แล้วลบโฟลเดอร์ทิ้ง

## D. ลด skill

* ยุบตัวขับเหลือ `/bloop:auto` ตัวเดียว: `<id>` สำหรับ issue ที่ระบุ, `--next` สำหรับ issue ถัดไปหนึ่งใบ และ `--all` สำหรับทั้ง board แทน `autopilot` ส่วน mode เป็นตัวตัดสินว่าจะถามอะไร ไม่ต้องมีคำสั่งแยกต่อโหมดอีก
* skill ที่เรียกจาก skill อื่นเท่านั้น (`write-spec`, `slice-plan`, `plan-route`, `prototyping`, `external-contract`, `write-check`, `evidence-pack`) ย้ายไปเป็นไฟล์ใน `references/` ของ skill แม่ จะได้ไม่กิน token ทุก session
* เป้าคือ always-on ต่ำกว่า 1,200 token วัดด้วย `claude plugin details` ผลจริงคือเหลือ 22 skill และราว 1,037 token ซึ่งผ่านเป้า token แล้ว จำนวน skill เลยไม่ต้องลดลงถึงราว 12 ตามที่ตั้งไว้ตอนแรก

## E. ตัวตรวจ code ซ้ำและ dependency ที่ไม่ได้ใช้

ตัวตรวจกลุ่มนี้ใช้ทุก mode เพราะ review ยิ่งเบา gate ยิ่งต้องหนัก

### เลือก tool ตามภาษา

`guardrails` ถามเป็นเมนูใน req 4 ต่อจากคำถามเรื่อง boundary

| ภาษา | code ซ้ำ ← แนะนำ | code และ dependency ที่ไม่ได้ใช้ ← แนะนำ |
| --- | --- | --- |
| TS/JS | `jscpd` ลงเป็น dev dependency | `knip` ได้ทั้งไฟล์, export และ dependency ที่ไม่ได้ใช้ dependency ที่ขาด และ export ซ้ำ ใน repo ใหญ่ที่มี code อยู่แล้วเลือก `knip --dependencies` ได้ |
| Go | `dupl` ใน golangci-lint ไม่ต้องลงอะไรเพิ่ม | `unused` ใน golangci-lint + `go mod tidy -diff` (Go 1.23 ขึ้นไป) |
| Python | pylint เปิดแค่ `duplicate-code` เพราะ ruff ไม่มีตัวตรวจนี้ | `deptry` ซึ่งจับ dependency ที่ไม่มีใคร import (`DEP002`) กับ import ที่ไม่มี dependency (`DEP001`) |

ทุกภาษามีตัวเลือก Skip และ `jscpd` ใช้แทนได้ทุกภาษา แต่ต้องมี Node.js ในเครื่องที่รัน gate

### ใส่ตรงไหน

* `checks.sh` ได้สอง step ใหม่ต่อจาก `boundary`: `duplicate code` กับ `unused code and dependencies` ทั้งสองต้องรัน offline ได้ tool ต้องเป็น dev dependency หรืออยู่ใน PATH ห้ามดึงด้วย `npx` ตอนรัน gate
* package เดียวกันที่มีสอง version (`pnpm dedupe --check`) ไม่อยู่ใน `checks.sh` เพราะต้องอ่าน metadata จาก registry ผ่าน network ให้ไปอยู่ใน `.github/workflows/audit.yml` ข้าง `pnpm audit`

### repo ที่มี code อยู่แล้ว: เริ่มจากเพดาน

ถ้ารันรอบแรกแล้ว fail ไม่ต้องให้คนเก็บกวาดทั้ง repo ก่อน ให้จดตัวเลขวันนี้เป็นเพดาน และบอกคนว่าเพดานลดลงได้อย่างเดียว

| tool | เพดาน |
| --- | --- |
| jscpd | `--threshold <เปอร์เซ็นต์ code ซ้ำวันนี้>` |
| knip | `--max-issues <จำนวนวันนี้>` |
| golangci-lint | `new-from-rev` เป็น commit วันนี้ ตรวจแค่ code ใหม่ |
| pylint, deptry | จดสิ่งที่เจอวันนี้เป็น ignore แต่ละตัวมี shortcut marker บอกว่าจะเอาออกเมื่อไหร่ |

repo ใหม่เริ่มที่ 0 คือ jscpd `--threshold 0` และ knip ไม่ใส่ `--max-issues`

### ไฟล์ที่ต้องแก้

| ไฟล์ | สิ่งที่เปลี่ยน |
| --- | --- |
| `templates/checks.sh` | สอง step ใหม่ |
| `skills/guardrails/references/menus.md` | เมนูต่อภาษา และส่วนเรื่องเพดาน |
| `skills/guardrails/SKILL.md` | ใส่ไว้ใน req 4 และ req 6 |
| `templates/workflows/audit.yml` | `pnpm dedupe --check` |
| `bin/detect` | ตรวจเจอ tool ที่ติดตั้งไว้แล้ว ส่งออกเป็น `static.duplicates` กับ `static.unused` |
| `bin/doctor` | เตือนเมื่อ tool ไม่อยู่ใน PATH และแจ้ง project เดิมที่ `checks.sh` ยังไม่มีสอง step นี้ |

flag ของ `jscpd`, `knip`, `deptry` และ `pnpm dedupe --check` เช็กกับ docs แล้ว ส่วน `go mod tidy -diff`, `dupl` และ `new-from-rev` ยังไม่ได้เช็ก

## F. skill `clean-code`

ที่มาคือ skill `cursor-clean-code` บน skills.sh แต่ไม่เอาไฟล์ต้นฉบับมาใช้ เขียนใหม่ด้วยคำของ bloop เองทั้งหมด ไม่ได้ copy ข้อความมา เลยไม่ต้องใส่ credit

### ทำไมไม่ติดตั้งตัวต้นฉบับตรง ๆ

* ตัวต้นฉบับสั่งให้รัน script ที่แถมมาด้วย (`node .agents/skills/cursor-clean-code/scripts/lint-boundaries.mjs`) แต่หน้าเว็บไม่ได้แสดง code ของ script นั้น เท่ากับให้รัน code ที่ไม่มีใครอ่านใน repo ของเรา
* หน้าเว็บบอกว่าเพิ่งเจอวันนี้ แต่มียอดติดตั้ง 31.3K ตัวเลขสองตัวนี้ขัดกัน ส่วน host อยู่บน surge.sh
* เนื้อหาเขียนให้ Cursor (`.cursor/rules`) และ code ตัวอย่างก็ขัดกับกฎของตัวเอง กฎบอกให้คืน error เป็น result object แต่ตัวอย่างคืนได้แค่ `{ ok: true }` แล้ว throw เมื่อพัง

### เอาอะไรมา

`references/code-rules.md` ของ bloop มีเรื่อง ladder, never add และ validation ที่ trust boundary อยู่แล้ว ข้อด้านล่างคือสิ่งที่ bloop ยังไม่มี

| กลุ่ม | กฎ | เครื่องตรวจได้ไหม |
| --- | --- | --- |
| type | TS เปิด `strict` กับ `noUncheckedIndexedAccess` ห้าม `any` แบบแอบแฝง | ได้: tsconfig + lint |
| error | คืน error ที่มี type หรือ result object ห้าม throw string ห้ามกลืน error ใน `catch` เปล่า | ได้บางส่วน: lint rule เรื่อง catch เปล่ากับ promise ที่ไม่มีใคร await |
| I/O | ทุก network, database และ subprocess call ต้องมี timeout และส่งสัญญาณยกเลิกต่อลงไปได้ retry ต้องมีจำนวนจำกัด มี backoff และ jitter | ไม่ได้: reviewer อ่าน |
| log | log แบบมีโครงสร้างที่จุดที่พัง ไม่หลุด secret หรือ token | ได้บางส่วน: `gitleaks` จับ secret ใน code ได้ แต่จับ secret ใน log ไม่ได้ |
| resource | payload ใหญ่ให้ stream แทนการโหลดทั้งก้อน ใช้ connection pool, regex และ validator ซ้ำ queue ต้องมี backpressure | ไม่ได้: reviewer อ่าน |
| performance | วัดก่อน optimize | ไม่ได้: reviewer อ่าน |
| coupling | ห้ามแชร์ state ที่แก้ได้ข้าม module | ได้บางส่วน: `no-circular` กับ rule กั้น layer |

### ใส่ตรงไหน

* กฎทั้งหมดอยู่ใน `references/clean-code.md` ไฟล์เดียว `build`, `reviewer-code` และ skill ใหม่อ่านไฟล์เดียวกัน
* skill `/bloop:clean-code` รวม `clean-comment` เข้ามาด้วย จำนวน skill เลยไม่เพิ่ม ใช้ตรวจ diff ก่อน commit ทั้งเรื่อง comment และกฎข้างบน แล้วรายงานพร้อมระดับ `[must]` หรือ `[should]`
* กฎที่เครื่องตรวจได้ให้ `guardrails` ใส่ลง gate: tsconfig flag, lint rule เรื่อง catch เปล่ากับ promise ที่ไม่มีใคร await และ rule แบบเดียวกันของ Go กับ Python
* `lite` ใช้ `reviewer-code` เป็น lens หลัก กฎชุดนี้เลยต้องเสร็จก่อนเฟสที่ลด review ใน `lite`

## ลำดับเฟส

เรียงให้แต่ละเฟสพิสูจน์ได้ในตัวเอง และเริ่มจากชิ้นที่เล็กที่สุดที่แก้ปัญหาได้ทันที

| เฟส | งาน | เสร็จเมื่อ |
| --- | --- | --- |
| 1 | C: แยก upstream | retro บน issue ทดสอบที่ต้นเหตุอยู่ใน plugin เขียนลง `.bloop/upstream/` และ `bin/job` ไม่เห็นไฟล์นั้น |
| 2 | B: key `mode` ใหม่ + migration | `bin/doctor` แปลง config เก่าทุกแบบในตารางได้ถูก, `bin/job` อ่าน `mode` แทน `trustLevel` และ test ของ `bin/` ผ่าน |
| 3 | E: ตัวตรวจ code ซ้ำและ dependency ที่ไม่ได้ใช้ ต้องเสร็จก่อนเฟส 5 เพราะ `lite` จะตัด review ออก | `bin/detect` เจอ tool ถูกใน repo ตัวอย่าง TS, Go และ Python และใน repo ตัวอย่างที่มี code ซ้ำหนึ่งก้อน `./checks.sh` แดง |
| 4 | F: skill `clean-code` | `/bloop:clean-code` บน diff ตัวอย่างที่มี `catch` เปล่าและ fetch ที่ไม่มี timeout จับได้ทั้งสองจุด และ `./checks.sh` แดงที่ `catch` เปล่า |
| 5 | B: brief เดียว + ตัดคำถาม git + ลด review ใน `lite` | issue ทดสอบใน `standard` หยุดรอคนครั้งเดียว และใน `lite` ไม่หยุดเลย นับจาก `auto.md` |
| 6 | A: npm installer | `npx` ใน repo เปล่าเขียน `.claude/settings.json` กับ `.bloop/config.json` ถูก เปิด Claude Code แล้วเห็น `/bloop:init` ส่วน repo ข้าง ๆ ไม่เห็น bloop |
| 7 | D: ยุบ skill | `claude plugin details` รายงาน always-on ต่ำกว่า 1,200 token และ flow ครบ 6 กล่องยังวิ่งจบ |
| 8 | ลองกับงานจริง | project เล็กใหม่ 1 ตัววิ่ง `lite` ตั้งแต่ `npx` จนถึง FR สุดท้าย ส่วน mocha วิ่ง `standard` แล้วจดจำนวนจุดที่หยุดรอคนกับเวลาต่อ issue เทียบกับวันนี้ |

## Slices

แต่ละ slice จบด้วย check ที่พิสูจน์ได้ และ commit แยกกัน ✋ คือ slice ที่ต้องรอคุณ

### เฟส 1 · แยก upstream

| # | slice | check |
| --- | --- | --- |
| 1.1 | `retro`, `debug` และ `watch` ถามว่าจุดที่ต้องแก้อยู่ที่ไหน ถ้าอยู่ใน plugin ให้เขียน `.bloop/upstream/<id>.md` จาก template ใหม่ | test fixture: retro ของ issue ที่ต้นเหตุอยู่ใน plugin ได้ไฟล์ใน `upstream/` ไม่ใช่ `issues/` |
| 1.2 | `bin/job` ไม่นับ `.bloop/upstream/` | JSON ของ `bin/job` บน fixture ไม่มี issue จาก `upstream/` |
| 1.3 | `bin/doctor --upstream` แสดงรายการและร่างเนื้อหา GitHub issue โดยไม่ส่ง | รันบน fixture ได้ร่าง exit 0 และไม่มี network call |
| 1.4 ✋ | ย้าย 6 issue ใน `.bloop/` ของ repo นี้ออก | `.bloop/issues/` ว่าง ร่าง issue ครบ 6 ใบ ส่งขึ้น GitHub ต่อเมื่อคุณตอบ yes |

### เฟส 2 · key `mode`

| # | slice | check |
| --- | --- | --- |
| 2.1 | `references/modes.md` เขียนใหม่เป็นตาราง `lite` / `standard` / `strict` พร้อมค่า default ของ `loop` | `bin/job` อ่าน mode จาก config ตัวอย่างทั้ง 3 แบบได้ถูก |
| 2.2 | `bin/doctor` แปลง config เก่า มี `--dry-run` | config เก่า 4 แบบในตารางแปลงได้ตรง และ `--dry-run` ไม่เขียนไฟล์ |
| 2.3 | skill ทุกตัวที่อ่าน `trustLevel` เปลี่ยนไปอ่าน `mode` | `grep trustLevel skills/` เหลือแค่ส่วน migration |

### เฟส 3 · ตัวตรวจ code ซ้ำและ dependency

| # | slice | check |
| --- | --- | --- |
| 3.1 | สอง step ใหม่ใน `templates/checks.sh` และ `pnpm dedupe --check` ใน `audit.yml` | repo ตัวอย่างที่มี code ซ้ำหนึ่งก้อน `./checks.sh` แดงที่ `duplicate code` |
| 3.2 | เมนูต่อภาษาและเรื่องเพดานใน `guardrails` | `guardrails` บน fixture TS, Go และ Python เสนอเมนูถูกภาษา |
| 3.3 | `bin/detect` กับ `bin/doctor` รู้จัก tool ใหม่ | detect บน fixture 4 แบบได้ค่าถูก และ doctor แจ้ง `checks.sh` เดิมที่ยังไม่มี step |

### เฟส 4 · skill `clean-code`

| # | slice | check |
| --- | --- | --- |
| 4.1 | `references/clean-code.md` เขียนด้วยคำของเราเอง | ทุกกฎในตาราง F มีอยู่ในไฟล์ และไม่มีประโยคที่ตรงกับต้นฉบับ |
| 4.2 | `skills/clean-code` แทน `skills/clean-comment` | จำนวน skill เท่าเดิม และ diff ตัวอย่างที่มี `catch` เปล่ากับ fetch ไม่มี timeout โดนจับทั้งสองจุด |
| 4.3 | `build` กับ `reviewer-code` อ่าน `references/clean-code.md` | `reviewer-code` บน diff ตัวอย่างเดียวกันให้ `[must]` |
| 4.4 | `guardrails` ใส่กฎที่เครื่องตรวจได้ลง gate | fixture ที่มี `catch` เปล่า `./checks.sh` แดง |

### เฟส 5 · ลดลายเซ็น

| # | slice | check |
| --- | --- | --- |
| 5.1 | template `brief.md` รวม restate กับ plan | `bin/job` อ่าน brief แล้วได้ state ถูก |
| 5.2 | `/bloop:sign <id> go` และ `--all go` อนุญาต protected path ที่ brief ระบุ | test ของ `bin/sign`: sign ครั้งเดียวแล้ว hook ยอมให้เขียน path ใน brief แต่ไม่ยอม path อื่น |
| 5.3 | ตัดคำถามเรื่อง push, PR และ mark ready | `auto.md` ของ issue ทดสอบไม่มีคำถามสามข้อนี้ |
| 5.4 | review ของ `lite`: `reviewer-code` และ `reviewer-security` เมื่อแตะ auth หรือเงิน ไม่มี approver | issue ทดสอบใน `lite` หยุด 0 ครั้ง ใน `standard` 1 ครั้ง นับจาก `auto.md` |
| 5.5 ✋ | `init` เสนอ allowlist ของ `bin/ship --merge` ลง `.claude/settings.json` | หลังคุณตอบ yes chat yes ทำให้ merge ได้จริง |

### เฟส 6 · npm installer

| # | slice | check |
| --- | --- | --- |
| 6.1 ✋ | เลือกชื่อ package แล้วสร้างโครง package | `npm pack` ผ่าน |
| 6.2 | `init` เลือก mode แล้วเขียน `.claude/settings.json` แบบ merge กับ `.bloop/config.json` | ใน repo เปล่าได้ไฟล์ถูก และใน repo ที่มี settings อยู่แล้ว key เดิมยังอยู่ครบ |
| 6.3 | `mode`, `doctor` และ `remove` | แต่ละคำสั่งบน fixture ได้ผลตามตาราง A |
| 6.4 | README เปลี่ยนวิธีติดตั้ง และลอง clone ใหม่ | clone ใหม่ เปิด Claude Code แล้วเห็น `/bloop:init` ส่วน repo ข้าง ๆ ไม่เห็น bloop |

### เฟส 7 · ยุบ skill

| # | slice | check |
| --- | --- | --- |
| 7.1 | `auto` รับ `--next` กับ `--all` แล้วลบ `autopilot`, `bypass` และ `brainrot` | issue ทดสอบวิ่งครบด้วย `/bloop:auto` ใน mode ทั้งสาม |
| 7.2 | skill ภายใน 7 ตัวย้ายไปเป็น `references/` ของ skill แม่ | `claude plugin details` รายงาน always-on ต่ำกว่า 1,200 token |

### เฟส 8 · ลองกับงานจริง

| # | slice | check |
| --- | --- | --- |
| 8.1 ✋ | project เล็กใหม่วิ่ง `lite` ตั้งแต่ `npx` จนถึง FR สุดท้าย | จำนวนจุดที่รอคน และเวลาต่อ issue |
| 8.2 ✋ | mocha วิ่ง `standard` | จำนวนจุดที่รอคนต่อ issue เทียบกับวันนี้ |

## ตัววัดว่ารื้อแล้วดีขึ้น

* จุดที่หยุดรอคนต่อ issue ตรงกับตารางเทียบในข้อ B
* always-on token ใน repo ที่ไม่ใช้ bloop เป็น 0
* issue เรื่อง plugin ใน `.bloop/issues/` ของ project เป็น 0
* `checks.sh` ของทุก project ที่ตั้งใหม่มี step `duplicate code` กับ `unused code and dependencies`

## คำถามที่ต้องตัดสินก่อนเริ่ม

1. `lite` ให้ merge `RISK: high` เองโดยแค่แจ้ง หรือให้ high รอคนแม้ใน `lite`
2. ชื่อ npm package: `@groovycorp/bloop`, `create-bloop` (ใช้เป็น `npm create bloop`) หรือชื่ออื่น ชื่อไหนว่างอยู่ยังไม่ได้เช็ก
3. issue ของ upstream ให้ร่างเป็น GitHub issue แล้วรอ yes หรือเก็บไว้เป็นไฟล์ในเครื่องอย่างเดียว
4. `feat/modes` ที่ยังไม่ merge (เพิ่ง rename `brainrod` เป็น `brainrot`) จะ merge ก่อนแล้วค่อยรื้อทับ หรือรื้อต่อบน branch นี้เลย

## สิ่งที่ตัดสินแล้วหลังทำเฟส 1–7

1. `--next` ทำ issue ถัดไปหนึ่งใบ ส่วน `--all` ทำทั้ง board ตามที่เขียนไว้ในข้อ D
2. `strict` merge ได้ด้วย `/bloop:sign <id> merge` เท่านั้น ต่อให้มี allow rule ก็ตาม `bin/ship` ไม่ยอม merge ถ้า `decision.md` ยังไม่มีใคร sign ส่วนใน `standard` allow rule ยังใช้ได้เหมือนเดิม
3. เหลือ 22 skill แต่ always-on ผ่านเป้า token แล้ว
4. grant ของ `go` อยู่ได้ 24 ชั่วโมง ส่วน `autoBudget` คุมทั้งรอบของ `--all`
5. PR #11 ของ `feat/modes` merge เข้า `main` ไปแล้ว ส่วน commit `5282dc1` ที่ push ตามมาทีหลังจะเข้า `main` ไปพร้อมกับ PR ของ `feat/overhaul`
