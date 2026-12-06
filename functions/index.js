/**
 * Shopora – trusted backend (Firebase Cloud Functions, 2nd gen).
 *
 * Everything that must not be controlled by the client lives here:
 *   - placing orders (price + stock validation, idempotent)
 *   - order status changes, cancellation, receipt confirmation, reviews
 *   - seller application review (assigns the `seller` custom claim)
 *   - product creation / editing / approval
 *   - admin operations (disable users, suspend sellers)
 *
 * The Flutter app can ONLY write: its own profile, cart, wishlist and the
 * `isRead` flag of its own notifications (see database.rules.json).
 */
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { setGlobalOptions } = require('firebase-functions/v2');
const admin = require('firebase-admin');

admin.initializeApp();
// Keep in sync with AppConstants.functionsRegion in the Flutter app.
setGlobalOptions({ region: 'us-central1', maxInstances: 10 });

const db = admin.database();

// Keep in sync with AppConstants in the Flutter app.
const DELIVERY_FEE = 150;
const FREE_DELIVERY_THRESHOLD = 5000;
const CATEGORIES = [
  'Electronics', 'Fashion', 'Beauty', 'Home & Furniture',
  'Food & Grocery', 'Sports', 'Books', 'Toys', 'Other',
];

// pending -> confirmed -> processing -> shipped -> delivered (cancel allowed early)
const NEXT = {
  pending: ['confirmed', 'cancelled'],
  confirmed: ['processing', 'cancelled'],
  processing: ['shipped', 'cancelled'],
  shipped: ['delivered'],
  delivered: [],
  cancelled: [],
};
const RANK = { pending: 0, confirmed: 1, processing: 2, shipped: 3, delivered: 4 };

// ------------------------------------------------------------------ helpers
const fail = (code, msg) => new HttpsError(code, msg);

function requireAuth(req) {
  if (!req.auth) throw fail('unauthenticated', 'Please sign in.');
  return req.auth.uid;
}
const isAdmin = (req) => req.auth?.token?.admin === true;
const isSeller = (req) => req.auth?.token?.role === 'seller';

function requireAdmin(req) {
  requireAuth(req);
  if (!isAdmin(req)) throw fail('permission-denied', 'Admin access required.');
}

function requireSeller(req) {
  requireAuth(req);
  if (!isSeller(req)) throw fail('permission-denied', 'Seller access required.');
}

async function requireActiveSeller(uid) {
  const snap = await db.ref(`sellers/${uid}`).once('value');
  const seller = snap.val();
  if (!seller || seller.status !== 'approved') {
    throw fail('permission-denied', 'Your seller account is not active.');
  }
  return seller;
}

async function requireActiveUser(uid) {
  const snap = await db.ref(`users/${uid}/accountStatus`).once('value');
  if (snap.val() === 'disabled') throw fail('permission-denied', 'Your account is disabled.');
}

function text(value, field, { min = 0, max = 300, required = true } = {}) {
  const s = typeof value === 'string' ? value.trim() : '';
  if (!s) {
    if (!required) return '';
    throw fail('invalid-argument', `${field} is required.`);
  }
  if (s.length < min) throw fail('invalid-argument', `${field} must be at least ${min} characters.`);
  if (s.length > max) throw fail('invalid-argument', `${field} must be at most ${max} characters.`);
  return s;
}

function phone(value) {
  const s = text(value, 'Phone number', { max: 20 });
  if (!/^[0-9+\-\s]{7,20}$/.test(s)) throw fail('invalid-argument', 'Enter a valid phone number.');
  return s;
}

function key(value, field) {
  if (typeof value !== 'string' || !/^[A-Za-z0-9_-]{6,128}$/.test(value)) {
    throw fail('invalid-argument', `Invalid ${field}.`);
  }
  return value;
}

function storageUrl(value, { required = false } = {}) {
  const s = typeof value === 'string' ? value.trim() : '';
  if (!s) {
    if (required) throw fail('invalid-argument', 'An image is required.');
    return '';
  }
  if (!/^https:\/\/firebasestorage\.googleapis\.com\//.test(s) || s.length > 800) {
    throw fail('invalid-argument', 'Invalid image URL.');
  }
  return s;
}

const shortId = (id) => `SHP-${id.slice(-8).toUpperCase()}`;
const cap = (s) => s.charAt(0).toUpperCase() + s.slice(1);

async function notify(uid, title, message, type = 'general', orderId = '') {
  await db.ref(`notifications/${uid}`).push({
    title, message, type, orderId, isRead: false, createdAt: Date.now(),
  });
}

async function notifyAdmins(title, message, type = 'general', orderId = '') {
  const snap = await db.ref('admins').once('value');
  const ids = Object.keys(snap.val() || {});
  await Promise.all(ids.map((id) => notify(id, title, message, type, orderId)));
}

/** Notifications must never make the main operation fail. */
async function safe(fn) {
  try { await fn(); } catch (e) { console.error('notify failed', e); }
}

/**
 * Atomically add `delta` to a product's stock. Never lets stock go below 0.
 * Returns true on success.
 */
async function adjustStock(productId, delta) {
  let ok = false;
  const res = await db.ref(`products/${productId}/stock`).transaction((cur) => {
    if (cur === null) return cur; // let the SDK retry with the server value
    if (typeof cur !== 'number' || cur + delta < 0) { ok = false; return undefined; }
    ok = true;
    return cur + delta;
  });
  return res.committed && ok && typeof res.snapshot.val() === 'number';
}

function overallStatus(sellers) {
  const statuses = Object.values(sellers).map((s) => s.status);
  const active = statuses.filter((s) => s !== 'cancelled');
  if (!active.length) return 'cancelled';
  return active.reduce((a, b) => (RANK[a] <= RANK[b] ? a : b));
}

// ============================================================== ORDERS ====

/**
 * Creates an order. Prices and stock are read from the database here, never
 * from the client. `requestId` makes the call idempotent (no duplicate orders).
 */
exports.placeOrder = onCall(async (req) => {
  const uid = requireAuth(req);
  if (req.auth.token.email_verified !== true) {
    throw fail('failed-precondition', 'Please verify your email before ordering.');
  }
  await requireActiveUser(uid);

  const d = req.data || {};
  const requestId = key(d.requestId, 'request id');
  const customerName = text(d.customerName, 'Name', { min: 2, max: 80 });
  const phoneNo = phone(d.phone);
  const address = text(d.deliveryAddress, 'Delivery address', { min: 10, max: 300 });
  const notes = text(d.notes, 'Notes', { max: 300, required: false });
  if (d.paymentMethod !== 'COD') throw fail('invalid-argument', 'Only Cash on Delivery is supported.');

  const rawItems = Array.isArray(d.items) ? d.items : [];
  if (!rawItems.length || rawItems.length > 30) throw fail('invalid-argument', 'Your order has no items.');
  const qty = {};
  for (const it of rawItems) {
    const pid = key(it && it.productId, 'product id');
    const q = Number(it.quantity);
    if (!Number.isInteger(q) || q < 1 || q > 99) throw fail('invalid-argument', 'Invalid quantity.');
    qty[pid] = (qty[pid] || 0) + q;
  }
  const pids = Object.keys(qty);

  // ---- idempotency: only one execution per requestId
  const reqRef = db.ref(`orderRequests/${uid}/${requestId}`);
  const claim = await reqRef.transaction((cur) => (cur === null ? { state: 'processing', at: Date.now() } : undefined));
  if (!claim.committed) {
    const cur = claim.snapshot.val();
    if (cur && cur.state === 'done' && cur.orderId) return { orderId: cur.orderId, duplicate: true };
    if (cur && cur.state === 'processing' && Date.now() - cur.at < 60000) {
      throw fail('already-exists', 'Your order is already being processed.');
    }
    await reqRef.set({ state: 'processing', at: Date.now() });
  }

  const taken = []; // [productId, quantity] successfully deducted
  try {
    // ---- validate products with server-side data
    const snaps = await Promise.all(pids.map((p) => db.ref(`products/${p}`).once('value')));
    const products = {};
    snaps.forEach((s, i) => {
      const p = s.val();
      const pid = pids[i];
      if (!p) throw fail('failed-precondition', 'A product in your order no longer exists.');
      if (p.status !== 'approved' || p.isActive === false) {
        throw fail('failed-precondition', `"${p.name}" is no longer available.`);
      }
      if (p.sellerId === uid) throw fail('failed-precondition', 'You cannot buy your own products.');
      if (typeof p.price !== 'number' || p.price <= 0) throw fail('failed-precondition', `"${p.name}" has an invalid price.`);
      if (typeof p.stock !== 'number' || p.stock < qty[pid]) {
        throw fail('failed-precondition', `Only ${Math.max(0, p.stock || 0)} of "${p.name}" left in stock.`);
      }
      products[pid] = p;
    });

    // ---- reserve stock (atomic per product, never negative)
    for (const pid of pids) {
      const ok = await adjustStock(pid, -qty[pid]);
      if (!ok) throw fail('failed-precondition', `Not enough stock for "${products[pid].name}".`);
      taken.push([pid, qty[pid]]);
    }

    // ---- build the order
    const orderId = db.ref('orders').push().key;
    const items = {};
    const sellers = {};
    const sellerItems = {};
    let subtotal = 0;
    for (const pid of pids) {
      const p = products[pid];
      const line = p.price * qty[pid];
      subtotal += line;
      items[pid] = {
        sellerId: p.sellerId, name: p.name, imageUrl: p.imageUrl || '',
        price: p.price, quantity: qty[pid],
      };
      if (!sellers[p.sellerId]) {
        sellers[p.sellerId] = { storeName: p.storeName || 'Store', status: 'pending', subtotal: 0 };
        sellerItems[p.sellerId] = {};
      }
      sellers[p.sellerId].subtotal += line;
      sellerItems[p.sellerId][pid] = items[pid];
    }
    const deliveryFee = subtotal >= FREE_DELIVERY_THRESHOLD ? 0 : DELIVERY_FEE;
    const total = subtotal + deliveryFee;
    const ts = Date.now();

    const updates = {};
    updates[`orders/${orderId}`] = {
      customerId: uid, customerName, phone: phoneNo, deliveryAddress: address, notes,
      items, sellers, subtotal, deliveryFee, total, paymentMethod: 'COD',
      status: 'pending', received: false, createdAt: ts, updatedAt: ts,
    };
    for (const sid of Object.keys(sellers)) {
      updates[`sellerOrders/${sid}/${orderId}`] = {
        customerId: uid, customerName, phone: phoneNo, deliveryAddress: address, notes,
        items: sellerItems[sid], total: sellers[sid].subtotal,
        status: 'pending', createdAt: ts, updatedAt: ts,
      };
    }
    for (const pid of pids) updates[`carts/${uid}/${pid}`] = null; // clear ordered items
    updates[`orderRequests/${uid}/${requestId}`] = { state: 'done', orderId, at: ts };
    await db.ref().update(updates);

    // ---- notifications (best effort)
    await safe(async () => {
      await notify(uid, 'Order placed', `Your order ${shortId(orderId)} has been placed.`, 'order', orderId);
      for (const sid of Object.keys(sellers)) {
        await notify(sid, 'New order', `You received a new order ${shortId(orderId)}.`, 'order', orderId);
      }
      await notifyAdmins('New order', `Order ${shortId(orderId)} was placed (Rs. ${total}).`, 'order', orderId);
    });

    return { orderId };
  } catch (err) {
    for (const [pid, q] of taken) await adjustStock(pid, q).catch(() => {});
    await reqRef.remove().catch(() => {});
    throw err;
  }
});

/**
 * Moves the given sellers' parts of an order to `newStatus`, keeping
 * orders/*, sellerOrders/* and stock consistent.
 */
async function applyStatus(orderId, targetSellerIds, newStatus, { strict }) {
  const snap = await db.ref(`orders/${orderId}`).once('value');
  const order = snap.val();
  if (!order) throw fail('not-found', 'Order not found.');
  const sellers = order.sellers || {};

  let targets = targetSellerIds.filter((s) => sellers[s]);
  if (!targets.length) throw fail('not-found', 'No matching store in this order.');
  const allowed = (s) => (NEXT[sellers[s].status] || []).includes(newStatus);
  if (strict) {
    for (const s of targets) {
      if (!allowed(s)) {
        throw fail('failed-precondition', `Cannot change from ${sellers[s].status} to ${newStatus}.`);
      }
    }
  } else {
    targets = targets.filter(allowed);
    if (!targets.length) throw fail('failed-precondition', `No store can move to ${newStatus} right now.`);
  }

  // Claim each transition atomically so a status can only be applied once.
  const claimed = [];
  for (const s of targets) {
    const expected = sellers[s].status;
    const res = await db.ref(`orders/${orderId}/sellers/${s}/status`).transaction((cur) => {
      if (cur === null) return cur;
      return cur === expected ? newStatus : undefined;
    });
    if (res.committed && res.snapshot.val() === newStatus) claimed.push(s);
  }
  if (!claimed.length) throw fail('aborted', 'The order was just updated. Please refresh.');

  const ts = Date.now();
  const fresh = (await db.ref(`orders/${orderId}/sellers`).once('value')).val() || {};
  const updates = {
    [`orders/${orderId}/status`]: overallStatus(fresh),
    [`orders/${orderId}/updatedAt`]: ts,
  };
  for (const s of claimed) {
    updates[`sellerOrders/${s}/${orderId}/status`] = newStatus;
    updates[`sellerOrders/${s}/${orderId}/updatedAt`] = ts;
  }
  await db.ref().update(updates);

  if (newStatus === 'cancelled') {
    for (const [pid, it] of Object.entries(order.items || {})) {
      if (claimed.includes(it.sellerId)) await adjustStock(pid, it.quantity).catch(() => {});
    }
  }
  return { order, claimed, sellers: fresh };
}

exports.updateOrderStatus = onCall(async (req) => {
  const uid = requireAuth(req);
  const d = req.data || {};
  const orderId = key(d.orderId, 'order id');
  const status = d.status;
  if (!Object.prototype.hasOwnProperty.call(NEXT, status) || status === 'pending') {
    throw fail('invalid-argument', 'Invalid status.');
  }

  let result;
  if (isAdmin(req)) {
    if (d.sellerId) {
      result = await applyStatus(orderId, [key(d.sellerId, 'seller id')], status, { strict: true });
    } else {
      const order = (await db.ref(`orders/${orderId}/sellers`).once('value')).val() || {};
      result = await applyStatus(orderId, Object.keys(order), status, { strict: false });
    }
  } else if (isSeller(req)) {
    await requireActiveSeller(uid);
    result = await applyStatus(orderId, [uid], status, { strict: true });
  } else {
    throw fail('permission-denied', 'Not allowed.');
  }

  await safe(async () => {
    const { order, claimed, sellers } = result;
    const names = claimed.map((s) => sellers[s].storeName).join(', ');
    const msg = status === 'cancelled'
      ? `${names} cancelled your order ${shortId(orderId)}.`
      : `Your order ${shortId(orderId)} is now ${cap(status)}${claimed.length ? ` (${names})` : ''}.`;
    await notify(order.customerId, `Order ${cap(status)}`, msg, 'order', orderId);
    if (isAdmin(req)) {
      for (const s of claimed) {
        await notify(s, `Order ${cap(status)}`, `Admin updated order ${shortId(orderId)} to ${cap(status)}.`, 'order', orderId);
      }
    }
  });
  return { ok: true };
});

/** Customer cancels an order that no store has accepted yet. */
exports.cancelOrder = onCall(async (req) => {
  const uid = requireAuth(req);
  const orderId = key((req.data || {}).orderId, 'order id');
  const order = (await db.ref(`orders/${orderId}`).once('value')).val();
  if (!order || order.customerId !== uid) throw fail('not-found', 'Order not found.');
  if (order.status !== 'pending') {
    throw fail('failed-precondition', 'This order can no longer be cancelled.');
  }
  const { claimed } = await applyStatus(orderId, Object.keys(order.sellers || {}), 'cancelled', { strict: true });
  await safe(async () => {
    for (const s of claimed) {
      await notify(s, 'Order cancelled', `Customer cancelled order ${shortId(orderId)}.`, 'order', orderId);
    }
    await notify(uid, 'Order cancelled', `Your order ${shortId(orderId)} was cancelled.`, 'order', orderId);
  });
  return { ok: true };
});

/** Customer confirms they received a delivered order. */
exports.confirmReceipt = onCall(async (req) => {
  const uid = requireAuth(req);
  const orderId = key((req.data || {}).orderId, 'order id');
  const order = (await db.ref(`orders/${orderId}`).once('value')).val();
  if (!order || order.customerId !== uid) throw fail('not-found', 'Order not found.');
  if (order.status !== 'delivered') throw fail('failed-precondition', 'Only delivered orders can be confirmed.');

  const res = await db.ref(`orders/${orderId}/received`).transaction((cur) => {
    if (cur === null) return cur;
    return cur === false ? true : undefined;
  });
  if (!res.committed || res.snapshot.val() !== true) {
    throw fail('already-exists', 'You already confirmed receipt of this order.');
  }
  await db.ref(`orders/${orderId}`).update({ receivedAt: Date.now(), updatedAt: Date.now() });
  await safe(async () => {
    for (const s of Object.keys(order.sellers || {})) {
      await notify(s, 'Order received', `Customer confirmed receipt of order ${shortId(orderId)}.`, 'order', orderId);
    }
  });
  return { ok: true };
});

/** Customer rates a product from an order they have received. */
exports.submitReview = onCall(async (req) => {
  const uid = requireAuth(req);
  const d = req.data || {};
  const orderId = key(d.orderId, 'order id');
  const productId = key(d.productId, 'product id');
  const rating = Number(d.rating);
  if (!Number.isInteger(rating) || rating < 1 || rating > 5) throw fail('invalid-argument', 'Rating must be 1 to 5.');
  const comment = text(d.comment, 'Comment', { max: 500, required: false });

  const order = (await db.ref(`orders/${orderId}`).once('value')).val();
  if (!order || order.customerId !== uid) throw fail('not-found', 'Order not found.');
  if (order.received !== true) throw fail('failed-precondition', 'Confirm receipt before reviewing.');
  const item = (order.items || {})[productId];
  if (!item) throw fail('invalid-argument', 'This product is not part of the order.');

  const claim = await db.ref(`orders/${orderId}/reviewed/${productId}`).transaction((cur) => (cur === null ? true : undefined));
  if (!claim.committed) throw fail('already-exists', 'You already reviewed this product.');

  try {
    await db.ref(`reviews/${productId}/${uid}_${orderId}`).set({
      customerId: uid, customerName: order.customerName, orderId, rating, comment, createdAt: Date.now(),
    });
    // The product may have been deleted meanwhile; only update if it exists.
    if ((await db.ref(`products/${productId}/name`).once('value')).exists()) {
      await db.ref(`products/${productId}/ratingSum`).transaction((c) => (c || 0) + rating);
      await db.ref(`products/${productId}/ratingCount`).transaction((c) => (c || 0) + 1);
    }
  } catch (e) {
    await db.ref(`orders/${orderId}/reviewed/${productId}`).remove().catch(() => {});
    throw e;
  }
  await safe(() => notify(item.sellerId, 'New review', `"${item.name}" received a ${rating}-star review.`, 'product'));
  return { ok: true };
});

// ============================================================== SELLERS ===

exports.submitSellerApplication = onCall(async (req) => {
  const uid = requireAuth(req);
  if (req.auth.token.email_verified !== true) throw fail('failed-precondition', 'Verify your email first.');
  if (isAdmin(req) || isSeller(req)) throw fail('failed-precondition', 'You are already a seller or admin.');
  await requireActiveUser(uid);

  const d = req.data || {};
  const data = {
    fullName: text(d.fullName, 'Full name', { min: 2, max: 80 }),
    storeName: text(d.storeName, 'Store name', { min: 3, max: 60 }),
    description: text(d.description, 'Description', { min: 10, max: 500 }),
    phone: phone(d.phone),
    address: text(d.address, 'Store address', { min: 8, max: 300 }),
    logoUrl: storageUrl(d.logoUrl),
  };

  const ref = db.ref(`sellerApplications/${uid}`);
  const existing = (await ref.once('value')).val();
  if (existing && existing.status === 'pending') throw fail('already-exists', 'Your application is already under review.');
  if (existing && existing.status === 'approved') throw fail('already-exists', 'Your application is already approved.');

  const ts = Date.now();
  await ref.set({
    ...data, uid, email: req.auth.token.email || '', status: 'pending',
    rejectionReason: '', createdAt: ts, updatedAt: ts,
  });
  await safe(() => notifyAdmins('New seller application', `${data.storeName} applied to become a seller.`, 'seller'));
  return { ok: true };
});

async function setSellerClaim(uid, isSellerRole) {
  const user = await admin.auth().getUser(uid);
  const claims = { ...(user.customClaims || {}) };
  if (isSellerRole) claims.role = 'seller'; else delete claims.role;
  await admin.auth().setCustomUserClaims(uid, claims);
}

exports.reviewSellerApplication = onCall(async (req) => {
  requireAdmin(req);
  const d = req.data || {};
  const uid = key(d.uid, 'user id');
  const decision = d.decision;
  if (!['approved', 'rejected'].includes(decision)) throw fail('invalid-argument', 'Invalid decision.');

  const ref = db.ref(`sellerApplications/${uid}`);
  const app = (await ref.once('value')).val();
  if (!app) throw fail('not-found', 'Application not found.');
  if (app.status === 'approved') throw fail('failed-precondition', 'Application is already approved.');
  const ts = Date.now();

  if (decision === 'rejected') {
    const reason = text(d.reason, 'Rejection reason', { min: 3, max: 300 });
    await ref.update({ status: 'rejected', rejectionReason: reason, updatedAt: ts, reviewedBy: req.auth.uid });
    await safe(() => notify(uid, 'Application rejected', `Your seller application was rejected: ${reason}`, 'seller'));
    return { ok: true };
  }

  await setSellerClaim(uid, true); // the custom claim is the real authorization
  await db.ref().update({
    [`sellers/${uid}`]: {
      userId: uid, storeName: app.storeName, description: app.description, phone: app.phone,
      address: app.address, logoUrl: app.logoUrl || '', email: app.email || '',
      fullName: app.fullName || '', status: 'approved', createdAt: ts,
    },
    [`users/${uid}/role`]: 'seller',
    [`sellerApplications/${uid}/status`]: 'approved',
    [`sellerApplications/${uid}/rejectionReason`]: '',
    [`sellerApplications/${uid}/updatedAt`]: ts,
    [`sellerApplications/${uid}/reviewedBy`]: req.auth.uid,
  });
  await safe(() => notify(uid, 'Application approved', `Congratulations! ${app.storeName} is now a Shopora store.`, 'seller'));
  return { ok: true };
});

/** Suspend or reactivate an approved seller. */
exports.setSellerStatus = onCall(async (req) => {
  requireAdmin(req);
  const d = req.data || {};
  const uid = key(d.uid, 'user id');
  const active = d.active === true;
  const seller = (await db.ref(`sellers/${uid}`).once('value')).val();
  if (!seller) throw fail('not-found', 'Seller not found.');

  await setSellerClaim(uid, active);
  const updates = {
    [`sellers/${uid}/status`]: active ? 'approved' : 'suspended',
    [`users/${uid}/role`]: active ? 'seller' : 'customer',
  };
  if (!active) {
    await admin.auth().revokeRefreshTokens(uid);
    const prods = (await db.ref('products').orderByChild('sellerId').equalTo(uid).once('value')).val() || {};
    for (const pid of Object.keys(prods)) updates[`products/${pid}/isActive`] = false;
  }
  await db.ref().update(updates);
  await safe(() => notify(
    uid,
    active ? 'Seller account reactivated' : 'Seller account suspended',
    active ? 'You can use your seller dashboard again.' : 'Your products are hidden. Contact the admin for details.',
    'seller',
  ));
  return { ok: true };
});

exports.updateStoreProfile = onCall(async (req) => {
  requireSeller(req);
  const uid = req.auth.uid;
  await requireActiveSeller(uid);
  const d = req.data || {};
  const data = {
    storeName: text(d.storeName, 'Store name', { min: 3, max: 60 }),
    description: text(d.description, 'Description', { min: 10, max: 500 }),
    phone: phone(d.phone),
    address: text(d.address, 'Store address', { min: 8, max: 300 }),
    logoUrl: storageUrl(d.logoUrl),
  };
  const updates = {};
  for (const [k, v] of Object.entries(data)) updates[`sellers/${uid}/${k}`] = v;
  // keep the denormalised store name on products in sync
  const prods = (await db.ref('products').orderByChild('sellerId').equalTo(uid).once('value')).val() || {};
  for (const pid of Object.keys(prods)) updates[`products/${pid}/storeName`] = data.storeName;
  await db.ref().update(updates);
  return { ok: true };
});

// ============================================================= PRODUCTS ===

function productFields(d, { partial }) {
  const out = {};
  const has = (k) => d[k] !== undefined;
  if (!partial || has('name')) out.name = text(d.name, 'Product name', { min: 2, max: 120 });
  if (!partial || has('description')) out.description = text(d.description, 'Description', { min: 10, max: 2000 });
  if (!partial || has('price')) {
    const p = Number(d.price);
    if (!Number.isFinite(p) || p <= 0 || p > 10000000) throw fail('invalid-argument', 'Enter a valid price.');
    out.price = Math.round(p * 100) / 100;
  }
  if (!partial || has('category')) {
    if (!CATEGORIES.includes(d.category)) throw fail('invalid-argument', 'Invalid category.');
    out.category = d.category;
  }
  if (!partial || has('stock')) {
    const s = Number(d.stock);
    if (!Number.isInteger(s) || s < 0 || s > 1000000) throw fail('invalid-argument', 'Enter a valid stock quantity.');
    out.stock = s;
  }
  if (!partial || has('imageUrl')) out.imageUrl = storageUrl(d.imageUrl, { required: true });
  if (has('isActive')) out.isActive = d.isActive === true;
  return out;
}

exports.createProduct = onCall(async (req) => {
  requireSeller(req);
  const uid = req.auth.uid;
  const seller = await requireActiveSeller(uid);
  const fields = productFields(req.data || {}, { partial: false });
  const ref = db.ref('products').push();
  const ts = Date.now();
  await ref.set({
    ...fields, sellerId: uid, storeName: seller.storeName,
    status: 'pending', isActive: true, ratingSum: 0, ratingCount: 0,
    createdAt: ts, updatedAt: ts,
  });
  await safe(() => notifyAdmins('Product needs approval', `${seller.storeName} added "${fields.name}".`, 'product'));
  return { productId: ref.key };
});

exports.updateProduct = onCall(async (req) => {
  const uid = requireAuth(req);
  const d = req.data || {};
  const productId = key(d.productId, 'product id');
  const asAdmin = isAdmin(req);
  if (!asAdmin) {
    requireSeller(req);
    await requireActiveSeller(uid);
  }
  const ref = db.ref(`products/${productId}`);
  const product = (await ref.once('value')).val();
  if (!product) throw fail('not-found', 'Product not found.');
  if (!asAdmin && product.sellerId !== uid) throw fail('permission-denied', 'This is not your product.');

  const fields = productFields(d, { partial: true });
  const updates = { ...fields, updatedAt: Date.now() };

  // Content changes by a seller must be re-approved by an admin.
  let needsReview = false;
  if (!asAdmin) {
    for (const k of ['name', 'description', 'category', 'imageUrl']) {
      if (k in fields && fields[k] !== product[k]) needsReview = true;
    }
    if (needsReview || product.status === 'rejected') {
      if (product.status !== 'pending') { updates.status = 'pending'; updates.rejectionReason = ''; }
    }
    if ('isActive' in fields && product.status !== 'approved') delete updates.isActive;
  }
  await ref.update(updates);
  if (updates.status === 'pending') {
    await safe(() => notifyAdmins('Product needs approval', `"${product.name}" was edited and needs review.`, 'product'));
  }
  return { ok: true };
});

exports.deleteProduct = onCall(async (req) => {
  const uid = requireAuth(req);
  const productId = key((req.data || {}).productId, 'product id');
  const product = (await db.ref(`products/${productId}`).once('value')).val();
  if (!product) throw fail('not-found', 'Product not found.');
  if (!isAdmin(req)) {
    requireSeller(req);
    if (product.sellerId !== uid) throw fail('permission-denied', 'This is not your product.');
  }
  await db.ref().update({ [`products/${productId}`]: null, [`reviews/${productId}`]: null });
  return { ok: true };
});

exports.reviewProduct = onCall(async (req) => {
  requireAdmin(req);
  const d = req.data || {};
  const productId = key(d.productId, 'product id');
  if (!['approved', 'rejected'].includes(d.decision)) throw fail('invalid-argument', 'Invalid decision.');
  const ref = db.ref(`products/${productId}`);
  const product = (await ref.once('value')).val();
  if (!product) throw fail('not-found', 'Product not found.');

  if (d.decision === 'rejected') {
    const reason = text(d.reason, 'Rejection reason', { min: 3, max: 300 });
    await ref.update({ status: 'rejected', rejectionReason: reason, updatedAt: Date.now() });
    await safe(() => notify(product.sellerId, 'Product rejected', `"${product.name}" was rejected: ${reason}`, 'product'));
  } else {
    await ref.update({ status: 'approved', rejectionReason: '', updatedAt: Date.now() });
    await safe(() => notify(product.sellerId, 'Product approved', `"${product.name}" is now live in the store.`, 'product'));
  }
  return { ok: true };
});

// ================================================================ ADMIN ===

exports.setUserDisabled = onCall(async (req) => {
  requireAdmin(req);
  const d = req.data || {};
  const uid = key(d.uid, 'user id');
  const disabled = d.disabled === true;
  if (uid === req.auth.uid) throw fail('failed-precondition', 'You cannot disable your own account.');
  const target = await admin.auth().getUser(uid);
  if ((target.customClaims || {}).admin === true) throw fail('permission-denied', 'Admin accounts cannot be disabled here.');

  await admin.auth().updateUser(uid, { disabled });
  if (disabled) await admin.auth().revokeRefreshTokens(uid);
  await db.ref(`users/${uid}/accountStatus`).set(disabled ? 'disabled' : 'active');
  return { ok: true };
});
