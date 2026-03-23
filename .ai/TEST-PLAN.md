# KitchenOwl Inventory Feature — Test Plan

**Target:** KitchenOwl test instance (URL provided at runtime)
**Login:** `kowl84` / `Liquefy!Deletion5!Twice`
**Date:** March 2026
**Branch:** `feat/pantry-inventory` on `theJPLBC/kitchenowl`

## Test Instructions

- **Every screenshot** must include the browser URL bar showing the current page URL.
- **Before each UI test**, wait 3 seconds after navigation for the page to fully load before asserting or capturing.
- **Pass condition** and **fail condition** are explicitly stated for each test.
- Tests are ordered so that earlier tests set up data used by later tests.

---

## Section A: API Functional Tests

These tests use direct HTTP requests against the API. No browser needed.

---

### A1: Authentication

**Action:** POST `/api/auth` with `{"username":"kowl84","password":"Liquefy!Deletion5!Twice","device":"test"}`
**Pass:** Response status 200, body contains `access_token` string.
**Fail:** Any non-200 status or missing access_token.

---

### A2: Household Feature Flags Exist

**Action:** GET `/api/household` with auth header.
**Pass:** First household object contains all three fields: `inventory_feature`, `inventory_detailed_quantities`, `inventory_auto_add`.
**Fail:** Any of the three fields is missing from the response.

---

### A3: Toggle inventory_feature Off

**Action:** POST `/api/household/{id}` with `{"inventory_feature": false}`.
Then GET `/api/household`.
**Pass:** GET response shows `inventory_feature: false`.
**Fail:** `inventory_feature` is still `true` after the POST.

---

### A4: Toggle inventory_feature Back On

**Action:** POST `/api/household/{id}` with `{"inventory_feature": true}`.
Then GET `/api/household`.
**Pass:** GET response shows `inventory_feature: true`.
**Fail:** `inventory_feature` is not `true`.

---

### A5: Create Storage Location — Fridge

**Action:** POST `/api/household/{id}/inventory/storage` with `{"name": "Fridge", "icon": "refrigerator", "ordering": 0}`.
**Pass:** Response status 200. Body contains `id`, `name: "Fridge"`, `icon: "refrigerator"`.
**Fail:** Non-200 status or missing fields.
**Save:** Store the returned `id` as `FRIDGE_ID`.

---

### A6: Create Storage Location — Freezer

**Action:** POST `/api/household/{id}/inventory/storage` with `{"name": "Freezer", "icon": "ac_unit", "ordering": 1}`.
**Pass:** Response status 200 with `name: "Freezer"`.
**Fail:** Non-200 status.
**Save:** Store as `FREEZER_ID`.

---

### A7: Create Storage Location — Pantry

**Action:** POST `/api/household/{id}/inventory/storage` with `{"name": "Pantry", "icon": "kitchen", "ordering": 2}`.
**Pass:** Response status 200 with `name: "Pantry"`.
**Fail:** Non-200 status.
**Save:** Store as `PANTRY_ID`.

---

### A8: Create Custom Storage Location — Cabinets

**Action:** POST `/api/household/{id}/inventory/storage` with `{"name": "Cabinets", "icon": "shelves", "ordering": 3}`.
**Pass:** Response status 200 with `name: "Cabinets"`.
**Fail:** Non-200 status.
**Save:** Store as `CABINETS_ID`.

---

### A9: List All Storage Locations

**Action:** GET `/api/household/{id}/inventory/storage`.
**Pass:** Response status 200. Array contains exactly 4 storages: Fridge, Freezer, Pantry, Cabinets.
**Fail:** Wrong count or missing storages.

---

### A10: Rename a Storage Location

**Action:** POST `/api/inventory/storage/{CABINETS_ID}` with `{"name": "Kitchen Cabinets"}`.
Then GET `/api/household/{id}/inventory/storage`.
**Pass:** The storage with id `CABINETS_ID` now has `name: "Kitchen Cabinets"`.
**Fail:** Name did not change.

---

### A11: Delete a Storage Location

**Action:** POST to create a temporary storage `{"name": "Delete Me"}`. Store its `id`.
Then DELETE `/api/inventory/storage/{temp_id}`.
Then GET `/api/household/{id}/inventory/storage`.
**Pass:** DELETE returns 200. The temp storage no longer appears in the list.
**Fail:** DELETE fails or storage still appears.

---

### A12: Add Butter to Fridge (with quantity)

**Action:** POST `/api/household/{id}/inventory/add-by-name` with `{"name": "Butter", "storage_id": FRIDGE_ID, "quantity": 2, "unit": "sticks", "low_stock_threshold": 0.5}`.
**Pass:** Response status 200. `item.name` is "Butter". `quantity` is 2.0. `unit` is "sticks". `low_stock_threshold` is 0.5. `storage.name` is "Fridge".
**Fail:** Any field missing or incorrect.
**Save:** Store as `BUTTER_ID`.

---

### A13: Add Milk to Fridge (with quantity)

**Action:** POST add-by-name with `{"name": "Milk", "storage_id": FRIDGE_ID, "quantity": 1, "unit": "gallon", "low_stock_threshold": 0.25}`.
**Pass:** Response 200. `quantity: 1.0`, `unit: "gallon"`.
**Fail:** Non-200 or wrong values.
**Save:** Store as `MILK_ID`.

---

### A14: Add Rice to Pantry (description only, no quantity)

**Action:** POST add-by-name with `{"name": "Rice", "storage_id": PANTRY_ID, "description": "5 lb bag, almost full"}`.
**Pass:** Response 200. `quantity` is `null`. `description` is "5 lb bag, almost full".
**Fail:** `quantity` is not null or description missing.
**Save:** Store as `RICE_ID`.

---

### A15: Add Canned Beans to Cabinets

**Action:** POST add-by-name with `{"name": "Canned Black Beans", "storage_id": CABINETS_ID, "quantity": 6, "unit": "cans"}`.
**Pass:** Response 200 with correct values.
**Fail:** Non-200.
**Save:** Store as `BEANS_ID`.

---

### A16: Add Duplicate Item to Same Storage — Quantity Increments

**Action:** POST add-by-name with `{"name": "Butter", "storage_id": FRIDGE_ID, "quantity": 3}`.
**Pass:** Response 200. `quantity` is now 5.0 (2 + 3). The `id` matches `BUTTER_ID` (same entry, not a new one).
**Fail:** Quantity is not 5.0 or a new inventory item was created.

---

### A17: Add Same Item to Different Storage — Distinct Entry

**Action:** POST add-by-name with `{"name": "Butter", "storage_id": FREEZER_ID, "quantity": 1, "unit": "sticks"}`.
**Pass:** Response 200. The returned `id` is different from `BUTTER_ID`. `storage.name` is "Freezer".
**Fail:** Same ID as fridge butter, or wrong storage.
**Save:** Store as `BUTTER_FREEZER_ID`.

---

### A18: List All Inventory Items

**Action:** GET `/api/household/{id}/inventory`.
**Pass:** Response 200. Array contains at least 5 items (Butter in fridge, Milk, Rice, Canned Black Beans, Butter in freezer).
**Fail:** Fewer than 5 items.

---

### A19: Filter Inventory by Storage

**Action:** GET `/api/household/{id}/inventory?storage_id={FRIDGE_ID}`.
**Pass:** Response 200. Every returned item has `storage.id` equal to `FRIDGE_ID`. Should include Butter and Milk but not Rice or Canned Black Beans.
**Fail:** Any item has a different storage.id, or Rice/Beans appear.

---

### A20: Search Inventory by Name — Exact

**Action:** GET `/api/household/{id}/inventory/search?query=Butter`.
**Pass:** Response 200. At least 1 result. All results have "Butter" in `item.name`.
**Fail:** 0 results or items without "Butter" in name.

---

### A21: Search Inventory by Name — Partial

**Action:** GET `/api/household/{id}/inventory/search?query=can`.
**Pass:** Response 200. Returns the "Canned Black Beans" item.
**Fail:** 0 results.

---

### A22: Search Inventory — No Results

**Action:** GET `/api/household/{id}/inventory/search?query=zzzznonexistent`.
**Pass:** Response 200. Empty array `[]`.
**Fail:** Non-200 or non-empty result.

---

### A23: Decrement Butter Quantity

**Action:** POST `/api/inventory/{BUTTER_ID}/decrement` with `{"amount": 2}`.
**Pass:** Response 200. `quantity` is now 3.0 (was 5.0).
**Fail:** Wrong quantity or non-200.

---

### A24: Decrement to Zero — Item Removed

**Action:** Create a test item with `quantity: 1`. POST decrement with `{"amount": 1}`.
**Pass:** Response 200 with `msg: "REMOVED"`. GET the item by ID returns 404.
**Fail:** Item still exists or no REMOVED message.

---

### A25: Decrement Below Zero — Item Removed

**Action:** Create a test item with `quantity: 0.3`. POST decrement with `{"amount": 1}`.
**Pass:** Response 200 with `msg: "REMOVED"`.
**Fail:** Item still exists.

---

### A26: Decrement Rejects Negative Amount

**Action:** POST `/api/inventory/{BUTTER_ID}/decrement` with `{"amount": -1}`.
**Pass:** Response status 400.
**Fail:** Status 200 (amount was applied).

---

### A27: Decrement Rejects Zero Amount

**Action:** POST `/api/inventory/{BUTTER_ID}/decrement` with `{"amount": 0}`.
**Pass:** Response status 400.
**Fail:** Status 200.

---

### A28: Decrement Item with No Quantity

**Action:** POST `/api/inventory/{RICE_ID}/decrement` with `{"amount": 1}`.
**Pass:** Response status 400 (Rice has no quantity set).
**Fail:** Status 200.

---

### A29: Low Stock — Item at Threshold

**Action:** POST `/api/inventory/{BUTTER_ID}` to set `{"quantity": 0.5, "low_stock_threshold": 0.5}`.
Then GET `/api/household/{id}/inventory/low-stock`.
**Pass:** `BUTTER_ID` appears in the low-stock list.
**Fail:** Butter not in the list.

---

### A30: Low Stock — Item Below Threshold

**Action:** POST to set Butter `{"quantity": 0.3}`.
GET low-stock.
**Pass:** `BUTTER_ID` still in list.
**Fail:** Not in list.

---

### A31: Low Stock — Item Above Threshold

**Action:** POST to set Butter `{"quantity": 5.0}`.
GET low-stock.
**Pass:** `BUTTER_ID` is NOT in the list.
**Fail:** Butter still in list.

---

### A32: Low Stock — Item Without Threshold Not Shown

**Action:** GET `/api/household/{id}/inventory/low-stock`.
**Pass:** `RICE_ID` (which has no threshold) does NOT appear.
**Fail:** Rice appears in low-stock list.

---

### A33: Expiring — Set Expiry and Verify

**Action:** POST `/api/inventory/{MILK_ID}` with `{"expires_at": "<5 days from now ISO>"}`.
Then GET `/api/household/{id}/inventory/expiring?days=7`.
**Pass:** `MILK_ID` appears in the expiring list.
**Fail:** Not in list.

---

### A34: Expiring — Outside Window

**Action:** POST `/api/inventory/{MILK_ID}` with `{"expires_at": "<20 days from now ISO>"}`.
GET expiring with `?days=7`.
**Pass:** `MILK_ID` does NOT appear.
**Fail:** Still appears in 7-day window.

---

### A35: Expiring — Wider Window Catches It

**Action:** GET expiring with `?days=30`.
**Pass:** `MILK_ID` appears.
**Fail:** Not in list.

---

### A36: Expiring — Already Expired Item

**Action:** Create a test item. POST to set expiry to 2 days ago.
GET expiring with default window.
**Pass:** The expired item appears in the list.
**Fail:** Not in list.
**Cleanup:** Delete the test item.

---

### A37: Delete Inventory Item

**Action:** DELETE `/api/inventory/{BUTTER_FREEZER_ID}`.
Then GET `/api/household/{id}/inventory`.
**Pass:** DELETE returns 200. `BUTTER_FREEZER_ID` no longer in the inventory list.
**Fail:** Item still present.

---

### A38: Unauthenticated Request Rejected

**Action:** GET `/api/household/{id}/inventory` with no Authorization header.
**Pass:** Response status 401.
**Fail:** Any other status.

---

### A39: Nonexistent Item Returns 404

**Action:** GET `/api/inventory/99999` with auth header.
**Pass:** Response status 404.
**Fail:** Any other status.

---

### A40: Special Characters in Item Name

**Action:** POST add-by-name with `{"name": "Jalapeño (Hot!) #1", "storage_id": FRIDGE_ID}`.
**Pass:** Response 200. `item.name` contains "Jalapeño".
**Fail:** Name corrupted or request failed.
**Cleanup:** Delete the created item.

---

## Section B: UI Functional Tests (Playwright)

These tests use a browser. Every screenshot must show the URL bar. Wait 3 seconds after each navigation before asserting.

---

### B1: Login to KitchenOwl

**Action:** Navigate to the target URL. Wait 3 seconds. Enter username `kowl84` and password `Liquefy!Deletion5!Twice`. Click login. Wait 3 seconds.
**Pass:** Page navigates to the household view. No error messages visible.
**Fail:** Login error shown or page does not load.
**Screenshot:** Capture after login completes — must show URL and main navigation.

---

### B2: Inventory Tab Visible in Navigation

**Action:** After login, look at the bottom navigation bar (mobile) or side rail (desktop).
Wait 3 seconds.
**Pass:** An "Inventory" tab/button is visible with an inventory icon (box/package icon).
**Fail:** No inventory option in navigation.
**Screenshot:** Capture the navigation area with Inventory tab highlighted — must show URL.

---

### B3: Navigate to Inventory Page

**Action:** Click the Inventory tab. Wait 3 seconds.
**Pass:** URL changes to contain `/inventory`. Page content loads (either items or empty state).
**Fail:** URL does not contain `/inventory` or page shows error.
**Screenshot:** Capture full inventory page — must show URL containing `/inventory`.

---

### B4: Empty Inventory State

**Action:** If no items exist in inventory yet, observe the page.
**Pass:** Message "Your inventory is empty" is visible. A floating + button is visible in the bottom-right corner.
**Fail:** No empty state message, or no + button visible.
**Screenshot:** Capture empty state with + button and URL.

---

### B5: Open Add Item Dialog

**Action:** Click the floating + button. Wait 2 seconds.
**Pass:** A bottom sheet/dialog opens with: "Add to Inventory" title, an "Item name" text field, a "Storage location" dropdown, "Quantity" field, "Unit" field, and an "Add Item" button.
**Fail:** Dialog does not open or any of the listed fields are missing.
**Screenshot:** Capture the open add-item dialog — must show URL.

---

### B6: Add "Chicken Breast" to Fridge via UI

**Action:** In the add dialog: type "Chicken Breast" in the name field. Select "Fridge" from the storage dropdown. Type "2" in quantity. Type "lbs" in unit. Click "Add Item". Wait 3 seconds.
**Pass:** Dialog closes. Inventory page now shows "Chicken Breast" under the Fridge section with quantity "2 lbs".
**Fail:** Item not visible on the page after adding.
**Screenshot:** Capture inventory page showing the newly added Chicken Breast — must show URL.

---

### B7: Add "Pasta" to Pantry via UI

**Action:** Click +. Type "Pasta" in name. Select "Pantry" from storage dropdown. Type "3" in quantity. Type "boxes" in unit. Click "Add Item". Wait 3 seconds.
**Pass:** Inventory page shows "Pasta" under the Pantry section with "3 boxes".
**Fail:** Item not visible.
**Screenshot:** Capture showing Pasta in Pantry section — must show URL.

---

### B8: Add "Olive Oil" to Kitchen Cabinets via UI (No Quantity)

**Action:** Click +. Type "Olive Oil" in name. Select "Kitchen Cabinets" from storage dropdown. Leave quantity and unit empty. Click "Add Item". Wait 3 seconds.
**Pass:** Inventory page shows "Olive Oil" under Kitchen Cabinets with an "In Stock" chip (not a quantity).
**Fail:** Item not visible or shows a quantity instead of "In Stock".
**Screenshot:** Capture showing Olive Oil with "In Stock" badge — must show URL.

---

### B9: Verify Items Grouped by Storage

**Action:** With items in multiple storages, scroll through the inventory page. Wait 3 seconds.
**Pass:** Items are visually grouped under storage section headers (e.g., "Fridge", "Pantry", "Kitchen Cabinets"). Each header shows the storage name and item count.
**Fail:** Items not grouped or headers missing.
**Screenshot:** Capture showing at least two storage groups with headers — must show URL.

---

### B10: Filter by Storage — Fridge Only

**Action:** Tap the "Fridge" filter chip near the top of the inventory page. Wait 2 seconds.
**Pass:** Only items in the Fridge are visible (e.g., Chicken Breast, Butter, Milk). Items from Pantry and Cabinets are hidden.
**Fail:** Items from other storages still visible.
**Screenshot:** Capture filtered view showing only Fridge items — must show URL.

---

### B11: Filter by Storage — Show All

**Action:** Tap the "All" filter chip. Wait 2 seconds.
**Pass:** All items across all storages are visible again.
**Fail:** Items still filtered.
**Screenshot:** Capture unfiltered inventory — must show URL.

---

### B12: Search for "Chicken"

**Action:** Tap the search bar. Type "Chicken". Wait 2 seconds.
**Pass:** Only items with "Chicken" in the name are shown (e.g., Chicken Breast).
**Fail:** Unrelated items still visible or search has no effect.
**Screenshot:** Capture search results for "Chicken" — must show URL.

---

### B13: Clear Search

**Action:** Clear the search bar text (tap X or delete text). Wait 2 seconds.
**Pass:** All inventory items are visible again.
**Fail:** Items still filtered.
**Screenshot:** Capture full inventory after clearing search — must show URL.

---

### B14: Tap Item to Open Detail Sheet

**Action:** Tap on "Chicken Breast" in the inventory list. Wait 2 seconds.
**Pass:** A bottom sheet opens showing: item name ("Chicken Breast"), storage location ("Fridge"), quantity ("2 lbs"). A "Use 1" button and a "Remove" button are visible.
**Fail:** Sheet does not open or is missing information/buttons.
**Screenshot:** Capture the detail sheet — must show URL.

---

### B15: Use 1 — Decrement via Detail Sheet

**Action:** In the Chicken Breast detail sheet, tap "Use 1". Wait 3 seconds. Then tap Chicken Breast again to reopen the sheet.
**Pass:** Quantity has decreased by 1 (now shows "1 lbs" or similar).
**Fail:** Quantity unchanged or item disappeared when it shouldn't have.
**Screenshot:** Capture the updated detail sheet showing decremented quantity — must show URL.

---

### B16: Remove Item via Detail Sheet

**Action:** Tap on "Chicken Breast" to open detail sheet. Tap "Remove". Wait 3 seconds.
**Pass:** "Chicken Breast" no longer appears in the inventory list.
**Fail:** Item still visible.
**Screenshot:** Capture inventory page without Chicken Breast — must show URL.

---

### B17: Swipe to Delete Item

**Action:** Swipe the "Pasta" item to the left. Complete the swipe. Wait 3 seconds.
**Pass:** Red delete background appeared during swipe. After completion, "Pasta" is removed from the list.
**Fail:** Swipe had no effect or item still present.
**Screenshot:** Capture inventory page without Pasta — must show URL.

---

### B18: Low Stock Warning Display

**Action:** Via API, set Butter to `{"quantity": 0.3, "low_stock_threshold": 0.5}`. Then refresh the inventory page in the browser. Wait 3 seconds.
**Pass:** Butter shows a warning icon (orange/amber) indicating low stock. The quantity chip may have an orange tint.
**Fail:** No visual low-stock indicator on Butter.
**Screenshot:** Capture showing low-stock indicator on Butter — must show URL.

---

### B19: Household Settings — Inventory Toggle Visible

**Action:** Navigate to the household settings page (typically via More → gear icon or settings). Wait 3 seconds.
**Pass:** In the features list, "Inventory" appears with a toggle switch and a drag handle for reordering.
**Fail:** Inventory not listed in features.
**Screenshot:** Capture settings page showing Inventory toggle — must show URL.

---

### B20: Disable Inventory Feature

**Action:** Toggle the Inventory switch OFF. Wait 3 seconds. Navigate back to the main household view.
**Pass:** The Inventory tab is no longer visible in the bottom navigation or side rail.
**Fail:** Inventory tab still visible.
**Screenshot:** Capture navigation without Inventory tab — must show URL.

---

### B21: Re-enable Inventory Feature

**Action:** Navigate back to household settings. Toggle Inventory switch ON. Wait 3 seconds. Navigate back to main view.
**Pass:** Inventory tab reappears in the navigation.
**Fail:** Tab does not return.
**Screenshot:** Capture navigation with Inventory tab restored — must show URL.

---

## Post-Test Summary

After completing all tests, report:
- **API tests passed:** ___ / 40
- **UI tests passed:** ___ / 21
- **Total passed:** ___ / 61
- **Failures with details:** list each failed test ID, what was expected, and what actually happened
- **Bugs found:** any new issues discovered during testing
- **Overall assessment:** READY FOR PRODUCTION / NEEDS FIXES
