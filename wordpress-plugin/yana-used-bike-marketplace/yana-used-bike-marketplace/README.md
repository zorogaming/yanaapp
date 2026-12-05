# Yana Used Bike Marketplace

Independent WordPress plugin backend for the mobile marketplace. It does not modify WooCommerce products, orders, cart, or checkout.

## Install

1. Upload `yana-used-bike-marketplace.zip` in **WordPress Admin → Plugins → Add New → Upload Plugin**.
2. Activate **Yana Used Bike Marketplace**.
3. Confirm the app's existing JWT Auth plugin accepts `Authorization: Bearer <JWT>` on custom REST routes.
4. Install the updated Android app after its API base is configured.

Seller listings do not require phone OTP verification. Approved listings show seller contact details for free. No Razorpay configuration is needed for this plugin.

## API

Base: `/wp-json/yana-bikes/v1`

| Method | Route | Access | Purpose |
| --- | --- | --- | --- |
| GET | `/listings` | Public | Approved listings only; supports brand, model, city, state, fuel_type, seller_type and pagination |
| GET | `/listings/{id}` | Public | Approved listing details and seller contact; registration number stays private |
| POST | `/media` | JWT user | Upload JPG, PNG or WebP image, maximum 12 MB |
| POST | `/listings` | JWT user | Submit listing with at least 5 uploaded photos; starts pending |
| GET | `/me/listings` | JWT user | Current seller listings and approval status |
| PATCH/DELETE | `/listings/{id}` | Owner or admin | Edit (returns to pending review) or remove own listing |
| GET | `/admin/listings?status=pending` | Administrator | Review listings |
| POST | `/admin/listings/{id}/status` | Administrator | Set status to active, rejected or sold |
| GET | `/admin/summary` | Administrator | Marketplace listing counts |

WordPress also adds a **Used Bikes** admin menu for pending/active/rejected/sold review with listing photos and seller details.

The JWT plugin must populate the WordPress current user for `permission_callback` checks. The app's login token is not accepted as a server credential unless that existing plugin validates it.

## Notes

- Listings and photos are private/pending until an administrator approves them.
- Seller contact is visible on approved listings. Registration number is removed from public REST responses.
- Existing unlock/payment records from older versions are retained in the database, but this version does not create payments or new unlock records.
- Database tables are created by WordPress on plugin activation.
- Back up the site database before installing any new production plugin.
