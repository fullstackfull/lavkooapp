import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_if_reached.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/category/widgets/department_drawer.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// The cabinet of the shop, with a drawer for every department. One that has something in it stands open; whatever the reader pulls out stays
/// so until it is pushed back.
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, this.showBackButton = false});

  final bool showBackButton;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  Set<int?>? _open;

  Set<int?> _openAmong(List<CategoryModel> departments) => _open ??= {
        departments
            .firstWhere((one) => one.totalProductCount != 0,
                orElse: () => departments.first)
            .id
      };

  void _pull(CategoryModel department) => setState(() {
        if (!_open!.remove(department.id)) _open!.add(department.id);
      });

  @override
  Widget build(BuildContext context) {
    final cabinet = context.watch<CategoryController>();
    final departments = cabinet.departments;
    if (departments.isEmpty) _open = null;

    return LavkooPage(
      screen: 'shop-categories',
      isNamedByItsHead: true,
      title: getTranslated('CATEGORY', context)!,
      hasBack: widget.showBackButton,
      onRefresh: () => cabinet.getCategoryList(true),
      actions: [
        LavkooRoundButton(
            icon: Icons.search_rounded,
            label: getTranslated('search_product', context)!,
            onTap: () => RouterHelper.getSearchRoute(action: RouteAction.push)),
      ],
      slivers: [
        if (departments.isEmpty)
          const SliverToBoxAdapter(
              child: LavkooIfReached(
                  child: LavkooSkeleton(count: 6, height: 108)))
        else
          SliverList.builder(
            itemCount: departments.length,
            itemBuilder: (context, index) {
              final department = departments[index];

              return DepartmentDrawer(
                key: ValueKey(department.id),
                department: department,
                isOpen: _openAmong(departments).contains(department.id),
                onPull: () => _pull(department),
              );
            },
          ),
      ],
    );
  }
}
