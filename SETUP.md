# Shopora – setup, deployment and testing guide

Shopora uses Realtime Database for application data and compressed image data.
Firestore and Firebase Storage are not used by the Flutter app. Cloud Functions
remain configured for checkout and order operations that need trusted stock/price checks.

```
lib/                      Flutter app (replace your old lib/ folder)
functions/                Cloud Functions (trusted backend) + admin bootstrap script
database.rules.json       Realtime Database security rules
firebase.json             Deploy configuration
pubspec_additions.yaml    Packages to add
```

> Nothing here has been deployed for you, and I could not compile or run the app in my
> environment (no Flutter SDK/Firebase access). Follow the steps below, run
> `flutter analyze`, and send me any error you see so it can be fixed.

## 1. Add packages
```
flutter pub add cloud_functions image_picker intl
flutter pub get
```
* **iOS** `Info.plist`: add `NSPhotoLibraryUsageDescription` (and `NSCameraUsageDescription`).
* **Android**: if the build asks for it, set `minSdk` to 23 in `android/app/build.gradle`.

## 2. Firebase console (one time)
1. **Authentication** → enable *Email/Password*.
2. **Realtime Database** → create a database (note its URL). If it is **not** in `us-central1`,
   add `databaseURL: 'https://…'` to your `firebase_options.dart`.
3. Cloud Functions are only needed for checkout and order operations; deploying them
   requires a Firebase billing plan that supports Cloud Functions.
4. If your Functions region is not `us-central1`, change it in `functions/index.js`
   (`setGlobalOptions`) **and** `AppConstants.functionsRegion`.

## 3. Deploy backend + rules
```
npm install -g firebase-tools
firebase login
firebase use <your-project-id>
cd functions && npm install && cd ..
firebase deploy --only functions,database
```

## 4. Create the first admin (securely)
Admin rights are a **custom claim**, never a database field and never selectable in the app.
1. Firebase console → Project settings → Service accounts → *Generate new private key*
   (keep the file private, never commit it).
2. Run:
```
cd functions
export GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccountKey.json
export DATABASE_URL=https://<project>-default-rtdb.firebaseio.com
node scripts/set-admin.js admin@yourdomain.com "A-Strong-Password-123"
```
3. Log in with that account in the app – you land on the Admin dashboard.

## 5. How roles and security work
| Concern | Implementation |
|---|---|
| Roles | Custom claims in the ID token (`admin: true`, `role: 'seller'`). `users/{uid}/role` is display-only and the rules refuse client changes. |
| Seller applications | Applications and approvals are stored in Realtime Database. Database rules restrict submissions to the verified owner and reviews to admins. |
| Orders | `placeOrder` re-reads prices and stock from the database, deducts stock in transactions, writes `orders`, per-seller `sellerOrders`, clears ordered cart items. Idempotent via `requestId` (no duplicates, no negative stock). |
| Status changes | `updateOrderStatus` / `cancelOrder` / `confirmReceipt` / `submitReview` – validated transitions, stock restored on cancel. Clients cannot write `orders` at all. |
| Multi-seller orders | One customer `orders/{id}` with per-store statuses (`sellers/{sid}/status`); overall status = least advanced active store. Each seller only reads their own `sellerOrders/{sid}/{id}` copy. |
| Products | Product metadata and compressed images are stored in Realtime Database. Seller changes return products to *pending*; admin approval is stored in Realtime Database. |
| Client writes | Only own profile, cart, wishlist, and `isRead` on own notifications. |

Sales numbers = **delivered** orders (cash is collected on delivery). Delivery fee is
Rs. 150, free from Rs. 5000 – change in both `functions/index.js` and `AppConstants`.

## 6. Architecture notes
* Feature folders as requested: `modules/{auth,customer,seller,admin,notifications}/…`,
  `data/{models,services}`, `app/{routes,theme,bindings}`.
  Shared widgets/utilities live in `core/` (the folder your project already used; it plays the
  role of `common/` from the brief).
* GetX bindings (`app/bindings/role_bindings.dart`) create each role's controllers when its home
  route opens and dispose all Firebase listeners on logout (`Get.offAllNamed`).
* Real-time: catalog, cart, wishlist, orders, seller orders, notifications and every admin list use
  `onValue` listeners.

## 7. Test plan (3 accounts)
**Customer** – register → verify email via link → log in → browse/search/filter/sort → add to
wishlist → add to cart → checkout (COD) → see *Order placed* → *My Orders* → try *Cancel* while
Pending → log out/in (cart + orders persist).

**Seller** – (as a customer) Profile → *Become a seller* → submit. Admin approves → *Open seller
dashboard* → add a product (image upload) → admin approves it → it appears for customers →
place an order as customer → seller sees it, moves Pending → Confirmed → Processing → Shipped →
Delivered (customer sees each change live + gets notifications).

**Back to customer** – *Confirm receipt* on the delivered order → *Rate & review* → rating appears
on the product.

**Admin** – approve/reject applications and products (with reasons), search/filter orders, change a
status, open customers → order history → disable/reactivate, check dashboard & reports.

Verify: restart the app (session persists), a second device sees updates instantly, ordering more than
the stock is rejected, double-tapping *Place order* creates one order.

## 8. Optional
Push notifications (FCM) were left out as the brief marks them optional; in-app notifications are
fully implemented.
