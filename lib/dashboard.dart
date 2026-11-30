import 'dart:ui';
import 'package:flutter/material.dart';
import 'new_order.dart';
import 'home.dart';
import 'workers.dart';
import 'inventory.dart';
import 'cost_calculator.dart';
import 'production.dart';
import 'settings.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  int selectedIndex = 0;
  bool isExpanded = false; // Controls See More / See Less toggle

  final SaveDetails detailsobject = SaveDetails(status: 'Not save');

  late final List<Widget> screens;

  @override
  void initState() {
    super.initState();

    screens = [
      const Home(),
      PrductCostListScreen(),
      WorkerScreen(adminGarmentsName: 'Al Selim Garments'),
      const InventoryScreen(),
      Order(saveDetails: detailsobject),
      ProductionScreen(adminGarmentsName: 'Al Selim Garments'),
      const SettingsScreen(),
    ];
  }

  Widget _navItem(IconData icon, String label, int index) {
    final bool isSelected = selectedIndex == index;

    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: isSelected
                ? const Color(0xFFDDF5E8)
                : Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              customBorder: const CircleBorder(),
              splashColor: const Color(0xFF15966A).withOpacity(0.25),
              highlightColor: const Color(0xFF15966A).withOpacity(0.12),
              onTap: () {
                if (index < screens.length) {
                  setState(() {
                    selectedIndex = index;
                    isExpanded = false;
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '$label screen is not implemented yet.',
                      ),
                    ),
                  );
                }
              },
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  icon,
                  size: 22,
                  color: isSelected
                      ? const Color(0xFF15966A)
                      : const Color(0xFF43A982),
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected
                  ? const Color(0xFF15966A)
                  : Theme.of(context).colorScheme.onSurface,    //for darkMode
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      // CRITICAL: Extends body behind the bottom nav bar so content shows through the blur
      extendBody: true,

      appBar: selectedIndex == 0
        ? null
      :AppBar(
        backgroundColor: const Color(0xFF15966A),
        elevation: 0,
        centerTitle: true,
        leading: selectedIndex != 0
            ? IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            setState(() {
              selectedIndex = 0;
            });
          },
        )
            : null,
        title: Text(
           selectedIndex == 1
              ? 'Product Costing List'
              : selectedIndex == 2
              ? 'Workers Details'
              : selectedIndex == 3
              ? 'Stock'
              : selectedIndex ==4
              ?'Add Product Details'
              : selectedIndex == 5
              ? 'Production'
              : 'Settings',

          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: screens[selectedIndex],

      // Floating Frosted Glass Bottom Navigation Bar
      bottomNavigationBar: selectedIndex == 0
          ? Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), // Floating look like bKash
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), // High blur effect
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.grey.shade900.withOpacity(0.10)
                    : Colors.white.withOpacity(0.10),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark
                    ? Colors.white.withOpacity(0.18)
                    : Colors.white.withOpacity(0.4),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Toggle Button ("See More" / "See Less")
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        isExpanded = !isExpanded;
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF15966A).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isExpanded ? 'See Less' : 'See More',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          const SizedBox(width: 3),
                          Icon(
                            isExpanded
                                ? Icons.keyboard_arrow_down
                                : Icons.keyboard_arrow_up,
                            size: 14,
                            color: const Color(0xFF15966A),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),

                  // First Row (Always Visible)
                  SizedBox(
                    height: 64,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _navItem(Icons.home, 'Home', 0),
                        _navItem(Icons.monetization_on, 'Cost', 1),
                        _navItem(Icons.person, 'Workers', 2),
                        _navItem(Icons.inventory_2, 'Stock', 3),
                      ],
                    ),
                  ),

                  // Second Row (Collapsible via See More)
                  if (isExpanded) ...[
                    const SizedBox(height: 2),
                    SizedBox(
                      height: 64,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _navItem(Icons.add_circle, 'Add Details', 4),
                          _navItem(Icons.factory, 'Production', 5),
                          //_navItem(Icons.person_add_alt_1, 'Customer', 6),
                          _navItem(Icons.settings, 'Settings', 6),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
        ),
      )
          : null,
    );
  }
}