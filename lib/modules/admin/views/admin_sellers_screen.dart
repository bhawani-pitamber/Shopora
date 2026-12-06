import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/seller_application.dart';
import '../controllers/admin_controller.dart';

class AdminSellersScreen extends StatefulWidget {
  const AdminSellersScreen({super.key});

  @override
  State<AdminSellersScreen> createState() => _AdminSellersScreenState();
}

class _AdminSellersScreenState extends State<AdminSellersScreen> {
  final c = Get.find<AdminController>();
  String _filter = 'pending';

  Future<void> _approve(SellerApplication a) async {
    final ok = await Ui.confirm(
      title: 'Approve seller',
      message: 'Approve "${a.storeName}" as a seller?',
      confirmText: 'Approve',
    );
    if (ok) await c.approveApplication(a);
  }

  Future<void> _reject(SellerApplication a) async {
    final reason = await Ui.askText(title: 'Reject application', hint: 'Reason for rejection', confirmText: 'Reject');
    if (reason != null) await c.rejectApplication(a, reason);
  }

  Future<void> _toggleSuspend(SellerApplication a) async {
    final active = c.sellerById(a.uid)?.isActive ?? true;
    final ok = await Ui.confirm(
      title: active ? 'Suspend seller' : 'Reactivate seller',
      message: active
          ? 'Suspend "${a.storeName}"? Their products will be hidden and they lose dashboard access.'
          : 'Reactivate "${a.storeName}"? They will regain dashboard access.',
      confirmText: active ? 'Suspend' : 'Reactivate',
      destructive: active,
    );
    if (ok) await c.setSellerActive(a.uid, !active);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Obx(() {
      if (c.isLoading.value) return const LoadingView();
      final list = _filter == 'all' ? c.applications.toList() : c.applications.where((a) => a.status == _filter).toList();
      return Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: ChipFilter(
            options: const ['pending', 'approved', 'rejected', 'all'],
            selected: _filter,
            onSelected: (v) => setState(() => _filter = v),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? AppEmptyState(icon: Icons.storefront_outlined, title: 'No $_filter applications', message: 'Seller applications will show up here.')
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final a = list[i];
                    final seller = c.sellerById(a.uid);
                    final suspended = seller != null && !seller.isActive;
                    return AppCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          NetImage(a.logoUrl, width: 48, height: 48, radius: 12, icon: Icons.storefront_rounded),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(a.storeName, style: t.titleSmall),
                              Text(a.fullName, style: t.bodySmall),
                            ]),
                          ),
                          StatusBadge(status: suspended ? 'Suspended' : capitalize(a.status)),
                        ]),
                        const SizedBox(height: 10),
                        AppInfoRow(icon: Icons.email_outlined, value: a.email),
                        const SizedBox(height: 4),
                        AppInfoRow(icon: Icons.phone_outlined, value: a.phone),
                        const SizedBox(height: 4),
                        AppInfoRow(icon: Icons.location_on_outlined, value: a.address),
                        const SizedBox(height: 4),
                        AppInfoRow(icon: Icons.info_outline, value: a.description),
                        if (a.isRejected && a.rejectionReason.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text('Rejection reason: ${a.rejectionReason}', style: t.bodySmall?.copyWith(color: AppColors.error)),
                        ],
                        Text('Submitted ${formatDate(a.createdAt)}', style: t.bodySmall),
                        if (a.isPending || a.isRejected || a.isApproved) const Divider(height: 22),
                        if (a.isPending || a.isRejected)
                          Row(children: [
                            if (a.isPending)
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.error, side: const BorderSide(color: AppColors.error)),
                                  onPressed: c.isBusy.value ? null : () => _reject(a),
                                  child: const Text('Reject'),
                                ),
                              ),
                            if (a.isPending) const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: c.isBusy.value ? null : () => _approve(a),
                                child: Text(a.isPending ? 'Approve' : 'Approve anyway'),
                              ),
                            ),
                          ]),
                        if (a.isApproved)
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: c.isBusy.value ? null : () => _toggleSuspend(a),
                              child: Text(suspended ? 'Reactivate seller' : 'Suspend seller'),
                            ),
                          ),
                      ]),
                    );
                  },
                ),
        ),
      ]);
    });
  }
}
