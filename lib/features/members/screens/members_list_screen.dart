import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../providers/members_provider.dart';
import '../widgets/member_card.dart';
import '../widgets/member_filter_tabs.dart';

class MembersListScreen extends StatefulWidget {
  const MembersListScreen({super.key});

  @override
  State<MembersListScreen> createState() => _MembersListScreenState();
}

class _MembersListScreenState extends State<MembersListScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('الأعضاء'),
          actions: [
            IconButton(
              icon: const Icon(
                Icons.add_circle_outline_rounded,
                color: AppColors.accent,
              ),
              onPressed: () =>
                  Navigator.pushNamed(context, RouteNames.addMember),
            ),
          ],
        ),
        body: Column(
          children: [
            _buildSearchBar(),
            const MemberFilterTabs(),
            Expanded(child: _buildMembersList()),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: AppColors.accent,
          onPressed: () => Navigator.pushNamed(context, RouteNames.addMember),
          child: const Icon(Icons.add_rounded, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(
          fontFamily: 'Cairo',
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'بحث بالاسم أو رقم الهاتف...',
          hintStyle: const TextStyle(
            fontFamily: 'Cairo',
            color: AppColors.textHint,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppColors.textHint,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.clear_rounded,
                    color: AppColors.textHint,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    context.read<MembersProvider>().setSearchQuery('');
                  },
                )
              : null,
        ),
        onChanged: (value) =>
            context.read<MembersProvider>().setSearchQuery(value),
      ),
    );
  }

  Widget _buildMembersList() {
    return Consumer<MembersProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) return const ShimmerList(count: 6);
        if (provider.error != null) {
          return ErrorStateWidget(message: provider.error!, onRetry: () {});
        }
        if (provider.members.isEmpty) {
          return EmptyStateWidget(
            title: 'لا يوجد أعضاء',
            subtitle: 'اضغط على + لإضافة عضو جديد',
            icon: Icons.people_outline_rounded,
            actionLabel: 'إضافة عضو',
            onAction: () => Navigator.pushNamed(context, RouteNames.addMember),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.paddingL,
          ),
          itemCount: provider.members.length,
          itemBuilder: (context, index) {
            final member = provider.members[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppDimensions.paddingM),
              child: MemberCard(
                member: member,
                onTap: () => Navigator.pushNamed(
                  context,
                  RouteNames.memberDetails,
                  arguments: {'memberId': member.id},
                ),
              ),
            );
          },
        );
      },
    );
  }
}
