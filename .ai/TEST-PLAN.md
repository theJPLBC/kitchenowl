# KitchenOwl Inventory Feature Test Plan

**Target:** KitchenOwl instance (URL provided at runtime)
**Login:** `kowl84` / `Liquefy!Deletion5!Twice`
**Date:** March 2026
**Feature Branch:** `feat/pantry-inventory` on `theJPLBC/kitchenowl`

---

## Pre-Test: Authentication & API Access

- [ ] POST `/api/auth` with credentials — returns 200 with access_token
- [ ] GET `/api/household` — returns household list with at least 1 household
- [ ] Household response includes `inventory_feature: true`
- [ ] Household response includes `inventory_detailed_quantities` field
- [ ] Household response includes `inventory_auto_add` field

---

## Test 1: Household Feature Flags

### 1.1 Default Values
- [ ] `inventory_feature` defaults to `true`
- [ ] `inventory_detailed_quantities` defaults to `false`
- [ ] `inventory_auto_add` defaults to `false`

### 1.2 Toggle Inventory Feature
- [ ] POST to household with `{"inventory_feature": false}` — succeeds
- [ ] GET household confirms `inventory_feature` is now `false`
- [ ] POST to household with `{"inventory_feature": true}` — re-enables
- [ ] GET household confirms `inventory_feature` is `true` again

---

## Test 2: Storage Location CRUD

### 2.1 Create Storages
- [ ] POST `/api/household/{id}/inventory/storage` with `{"name": "Fridge", "icon": "refrigerator", "ordering": 0}` — returns 200 with storage object containing id, name, icon
- [ ] POST to create "Freezer" with icon "ac_unit" — returns 200
- [ ] POST to create "Pantry" with icon "kitchen" — returns 200

### 2.2 List Storages
- [ ] GET `/api/household/{id}/inventory/storage` — returns array with 3 storages
- [ ] Storages sorted by ordering then name

### 2.3 Update Storage
- [ ] POST `/api/inventory/storage/{id}` with `{"name": "Main Fridge"}` — returns 200 with updated name
- [ ] POST with `{"icon": "kitchen_fridge"}` — returns 200 with updated icon
- [ ] POST with `{"ordering": 5}` — returns 200 with updated ordering

### 2.4 Delete Storage
- [ ] POST to create a temporary "Temp Storage"
- [ ] DELETE `/api/inventory/storage/{temp_id}` — returns 200
- [ ] GET storages — temp storage no longer in list

---

## Test 3: Inventory Item CRUD

### 3.1 Add Items by Name
- [ ] POST `/api/household/{id}/inventory/add-by-name` with `{"name": "Butter", "storage_id": {fridge_id}, "quantity": 2, "unit": "sticks", "low_stock_threshold": 0.5}` — returns 200
- [ ] Response includes nested `item` object with name "Butter" and nested `storage` object
- [ ] Response shows `quantity: 2.0`, `unit: "sticks"`, `low_stock_threshold: 0.5`
- [ ] POST with `{"name": "Milk", "storage_id": {fridge_id}, "quantity": 1, "unit": "gallon", "low_stock_threshold": 0.25}` — returns 200
- [ ] POST with `{"name": "Rice", "storage_id": {pantry_id}, "description": "5 lb bag, almost full"}` (no quantity) — returns 200 with `quantity: null`

### 3.2 Duplicate Handling
- [ ] POST same "Butter" to same fridge storage with `quantity: 3` — quantity increments to 5.0 (not a new entry)
- [ ] POST "Butter" to freezer storage — creates a distinct new entry (different ID from fridge butter)

### 3.3 Get Single Item
- [ ] GET `/api/inventory/{butter_id}` — returns 200 with full item, storage, quantity, unit, thresholds

### 3.4 Update Item
- [ ] POST `/api/inventory/{id}` with `{"quantity": 10}` — returns 200 with updated quantity
- [ ] POST with `{"storage_id": {other_storage_id}}` — moves item to new storage
- [ ] POST with `{"expires_at": "2026-04-15T00:00:00"}` — sets expiry date
- [ ] POST with `{"low_stock_threshold": 2.0}` — updates threshold
- [ ] POST with `{"description": "organic, unsalted"}` — updates description

### 3.5 Delete Item
- [ ] DELETE `/api/inventory/{id}` — returns 200
- [ ] GET all inventory — deleted item no longer in list

---

## Test 4: Inventory Listing & Search

### 4.1 List All
- [ ] GET `/api/household/{id}/inventory` — returns all inventory items across all storages
- [ ] Items are sorted by item name alphabetically

### 4.2 Filter by Storage
- [ ] GET `/api/household/{id}/inventory?storage_id={fridge_id}` — returns only items in fridge
- [ ] All returned items have `storage.id` matching fridge_id

### 4.3 Search
- [ ] GET `/api/household/{id}/inventory/search?query=Butter` — returns items matching "Butter"
- [ ] GET with `query=but` (partial, case-insensitive) — still returns Butter items
- [ ] GET with `query=zzzznonexistent` — returns empty array `[]`

---

## Test 5: Quantity Decrement

### 5.1 Normal Decrement
- [ ] Set an item to quantity 5.0
- [ ] POST `/api/inventory/{id}/decrement` with `{"amount": 2}` — returns 200, quantity now 3.0

### 5.2 Decrement to Zero
- [ ] Set an item to quantity 1.0
- [ ] POST decrement with `{"amount": 1}` — returns 200 with `msg: "REMOVED"`
- [ ] Item no longer appears in inventory listing

### 5.3 Decrement Below Zero
- [ ] Create item with quantity 0.5
- [ ] POST decrement with `{"amount": 1}` — returns 200 with `msg: "REMOVED"`
- [ ] Item removed from inventory

### 5.4 Edge Cases
- [ ] Decrement item with no quantity set (quantity is null) — returns 400 error
- [ ] Decrement with `{"amount": -1}` (negative) — returns 400 or validation error

---

## Test 6: Low Stock Detection

### 6.1 Low Stock Triggering
- [ ] Set item: quantity=1.0, low_stock_threshold=1.0 (at threshold)
- [ ] GET `/api/household/{id}/inventory/low-stock` — item appears in list
- [ ] Set item: quantity=0.5 (below threshold) — still appears in low-stock
- [ ] Set item: quantity=5.0 (above threshold) — does NOT appear in low-stock

### 6.2 Items Without Thresholds
- [ ] Item with no low_stock_threshold — does NOT appear in low-stock list
- [ ] Item with no quantity (null) — does NOT appear in low-stock list

---

## Test 7: Expiring Items

### 7.1 Expiry Within Default Window
- [ ] Set item expiry to 5 days from now
- [ ] GET `/api/household/{id}/inventory/expiring` (default 7 days) — item appears

### 7.2 Expiry Outside Window
- [ ] Set item expiry to 20 days from now
- [ ] GET with `?days=7` — item does NOT appear
- [ ] GET with `?days=30` — item DOES appear

### 7.3 Edge Cases
- [ ] Item with no expiry date — does NOT appear in any expiring query
- [ ] Item already expired (expiry in the past) — DOES appear in expiring list
- [ ] Clean up expired test items

---

## Test 8: Batch Import from Shopping List

### 8.1 Batch Add
- [ ] Create items in the item catalog first (via `/api/household/{id}/item`)
- [ ] POST `/api/household/{id}/inventory/from-shoppinglist` with array of items — returns 200 with created items

### 8.2 Batch Increment
- [ ] Batch add an item that already exists in inventory — quantity increments instead of duplicating

### 8.3 Invalid Items
- [ ] Batch with invalid item_id (99999) — that item is skipped, others succeed
- [ ] Returns empty array or partial results

---

## Test 9: Edge Cases & Security

### 9.1 Authentication
- [ ] GET inventory without auth header — returns 401

### 9.2 Not Found
- [ ] GET `/api/inventory/99999` (nonexistent item) — returns 404
- [ ] DELETE `/api/inventory/99999` — returns 404

### 9.3 Data Integrity
- [ ] Item name with special characters ("Jalapeño (Hot!) #1") — handled correctly, name preserved
- [ ] Very long item name (200+ characters) — truncated to 128 characters
- [ ] Clean up special character test items

---

## Test 10: Frontend UI (Browser/Playwright)

### 10.1 Navigation
- [ ] Navigate to the KitchenOwl web app, login
- [ ] Bottom navigation bar shows "Inventory" tab with inventory icon
- [ ] Click Inventory tab — navigates to inventory page
- [ ] Screenshot: inventory tab visible in navigation

### 10.2 Empty State
- [ ] If inventory is empty: shows empty state with "Your inventory is empty" message and inventory icon
- [ ] Screenshot: empty inventory state

### 10.3 Storage Filter Chips
- [ ] After adding storages via API: filter chips appear (All, Fridge, Freezer, Pantry)
- [ ] "All" chip selected by default
- [ ] Clicking a storage chip filters to show only items in that storage
- [ ] Screenshot: filter chips visible

### 10.4 Item Display
- [ ] Items with quantity show quantity chip (e.g. "2 sticks")
- [ ] Items without quantity show "In Stock" chip
- [ ] Items grouped by storage location with storage headers
- [ ] Low stock items show warning icon (orange)
- [ ] Screenshot: populated inventory with items in multiple storages

### 10.5 Search
- [ ] Search bar visible at top of inventory page
- [ ] Type a search query — items filter in real-time
- [ ] Clear search — all items return
- [ ] Screenshot: search results

### 10.6 Item Detail Sheet
- [ ] Tap an inventory item — bottom sheet opens with details
- [ ] Sheet shows: item name, storage, quantity, description, expiry (if set), low stock threshold (if set)
- [ ] "Use 1" button visible for items with quantity
- [ ] "Remove" button visible
- [ ] Screenshot: item detail sheet

### 10.7 Swipe to Delete
- [ ] Swipe an item left — red delete background appears
- [ ] Complete swipe — item removed from inventory
- [ ] Screenshot: swipe delete action

### 10.8 Household Settings
- [ ] Navigate to household settings (More → Settings)
- [ ] Inventory appears in the features list with toggle switch
- [ ] Toggle inventory off — inventory tab disappears from navigation
- [ ] Toggle inventory on — inventory tab reappears
- [ ] Inventory can be reordered in the view list
- [ ] Screenshot: household settings with inventory toggle

---

## Post-Test Summary

After completing all tests, note:
- Total tests passed: ___ / ___
- Failures with details:
- Features that need revision:
- Features that work but need polish:
- Overall assessment: READY FOR PRODUCTION / NEEDS FIXES
