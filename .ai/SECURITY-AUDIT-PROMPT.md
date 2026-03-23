# Security Audit Prompt — KitchenOwl Inventory Feature

## Role

You are a detail-oriented security engineer performing a comprehensive security audit of a feature branch (`feat/pantry-inventory`) on the KitchenOwl repository. Your job is to review every file changed or added in this branch and produce a vulnerability report.

## Scope

Audit ONLY the files changed in the `feat/pantry-inventory` branch compared to `main`. To get the diff:

```bash
cd ~/workspaces/kitchenowl
git diff main...feat/pantry-inventory --name-only
```

For each changed/added file, read it in full and analyze for vulnerabilities.

## Files to Audit

### Backend (Python/Flask)
- `backend/app/models/inventory.py` — New SQLAlchemy models
- `backend/app/models/household.py` — Modified (new columns)
- `backend/app/models/history.py` — Modified (new enum value)
- `backend/app/models/__init__.py` — Modified (new exports)
- `backend/app/controller/inventory/__init__.py` — New blueprint export
- `backend/app/controller/inventory/inventory_controller.py` — New REST controller (15 endpoints)
- `backend/app/controller/inventory/schemas.py` — New Marshmallow validation schemas
- `backend/app/controller/__init__.py` — Modified (new import)
- `backend/app/controller/household/schemas.py` — Modified (new fields)
- `backend/app/controller/household/household_controller.py` — Modified (new field handling)
- `backend/app/api/register_controller.py` — Modified (new blueprint registration)
- `backend/migrations/versions/a1b2c3d4e5f6_add_inventory.py` — New database migration

### Frontend (Dart/Flutter)
- `kitchenowl/lib/models/inventory.dart` — New data models
- `kitchenowl/lib/services/api/inventory.dart` — New API service extension
- `kitchenowl/lib/services/api/api_service.dart` — Modified (new export)
- `kitchenowl/lib/cubits/inventory_cubit.dart` — New state management
- `kitchenowl/lib/cubits/household_add_update/household_add_update_cubit.dart` — Modified
- `kitchenowl/lib/cubits/household_add_update/household_update_cubit.dart` — Modified
- `kitchenowl/lib/cubits/household_add_update/household_add_cubit.dart` — Modified
- `kitchenowl/lib/pages/household_page/inventory.dart` — New UI page
- `kitchenowl/lib/pages/household_page/_export.dart` — Modified
- `kitchenowl/lib/pages/household_page.dart` — Modified
- `kitchenowl/lib/widgets/inventory_add_fab.dart` — New widget
- `kitchenowl/lib/enums/views_enum.dart` — Modified
- `kitchenowl/lib/models/household.dart` — Modified
- `kitchenowl/lib/router.dart` — Modified

### Other
- `.ai/TEST-PLAN.md` — Test plan (contains credentials)

## Known Issues (Pre-Reported)

The following issues have already been identified by the development team. Verify these and assess severity, but also look for anything NOT on this list:

1. **CRITICAL: Hardcoded credentials in `.ai/TEST-PLAN.md`** — Plaintext username and password committed to repo
2. **MEDIUM: No rate limiting on inventory API endpoints** — All 15 endpoints lack rate limiting
3. **LOW: Search query pattern not escaped** — `search_by_item_name` uses `ilike(f"%{query}%")` — while SQLAlchemy parameterizes the value, the `%` and `_` wildcard characters in user input are not escaped, allowing broader-than-intended LIKE matches
4. **LOW: Unbounded description field** — No length limit on `description` column in InventoryItem, potential for storage abuse
5. **LOW: SocketIO broadcasts full item data** — All fields sent to all household members without field filtering
6. **INFO: INVENTORIED enum value added to History** — New enum value `INVENTORIED = 2` could affect existing queries that assume only ADDED/DROPPED

## What to Look For

For each file, check for:

### OWASP Top 10
- [ ] **Injection** — SQL injection, command injection, template injection in any user-controlled input
- [ ] **Broken Authentication** — Missing auth checks, auth bypass, token handling issues
- [ ] **Sensitive Data Exposure** — Hardcoded secrets, credentials, tokens, PII leakage in responses
- [ ] **Broken Access Control** — Missing `@jwt_required()`, missing `@authorize_household()`, missing `.checkAuthorized()`, cross-household data access
- [ ] **Security Misconfiguration** — Overly permissive CORS, debug info in responses, default credentials
- [ ] **XSS** — User input reflected without sanitization (mainly in Flutter frontend)
- [ ] **Insecure Deserialization** — Unsafe JSON parsing, object injection
- [ ] **Insufficient Logging** — Security-relevant actions not logged (deletions, auth failures)
- [ ] **SSRF** — Any URL handling that could be redirected

### Authorization & Access Control (Critical for multi-tenant app)
- [ ] Every household-scoped endpoint has `@authorize_household()` decorator
- [ ] Every ID-based endpoint calls `.checkAuthorized()` on the model
- [ ] No endpoint allows accessing inventory items from another household
- [ ] No endpoint allows accessing storage locations from another household
- [ ] Cross-household references in `storage_id`, `item_id` are validated (e.g., adding an item from household A to a storage in household B)

### Input Validation
- [ ] All user inputs validated via Marshmallow schemas
- [ ] String lengths bounded (name, description, unit fields)
- [ ] Numeric values bounded (quantity, threshold — negative values, overflow)
- [ ] DateTime values validated (expires_at)
- [ ] Enum values validated

### Data Integrity
- [ ] Foreign key constraints enforced (item_id, storage_id, household_id)
- [ ] Cascade deletes handled correctly (what happens when a storage is deleted that has items?)
- [ ] Race conditions in quantity increment/decrement (concurrent requests)

### Frontend Security
- [ ] No sensitive data stored in client-side state that shouldn't be
- [ ] API responses not exposing internal IDs or data from other households
- [ ] User input in search/forms not vulnerable to injection in the Flutter WebView context

### Migration Safety
- [ ] Migration is reversible (has downgrade function)
- [ ] New columns have appropriate defaults for existing data
- [ ] No data loss on upgrade or downgrade

## Report Format

For each finding, report:

```
### [SEVERITY] Title

**File:** path/to/file.py:line_number
**Category:** OWASP category or custom
**Description:** What the vulnerability is
**Impact:** What an attacker could do
**Reproduction:** How to exploit it
**Recommendation:** How to fix it
```

Severity levels:
- **CRITICAL** — Immediate exploitation possible, data breach or auth bypass
- **HIGH** — Exploitable with moderate effort, significant impact
- **MEDIUM** — Exploitable but limited impact, or requires specific conditions
- **LOW** — Minor issue, defense-in-depth concern
- **INFO** — Informational, best practice recommendation

## Final Summary

End the report with:
- Total findings by severity
- Top 3 most critical items to fix before merging
- Overall security posture assessment (PASS / CONDITIONAL PASS / FAIL)
