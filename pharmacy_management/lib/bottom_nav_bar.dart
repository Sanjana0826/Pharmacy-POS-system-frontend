import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';

class PharmacyBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemTapped;

  const PharmacyBottomNavBar({
    required this.selectedIndex,
    required this.onItemTapped,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: selectedIndex,
      onTap: onItemTapped,
      selectedItemColor: Theme.of(context).primaryColor,
      unselectedItemColor: Colors.grey.shade600,
      backgroundColor: Colors.white,
      type: BottomNavigationBarType.fixed,
      selectedLabelStyle: GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelStyle: GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.w400,
      ),
      items: [
        BottomNavigationBarItem(
          icon: Icon(Icons.group).animate().scale(
                duration: 600.ms,
                delay: 200.ms,
              ),
          label: 'Suppliers',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.add_circle).animate().scale(
                duration: 600.ms,
                delay: 400.ms,
              ),
          label: 'Add',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.payment).animate().scale(
                duration: 600.ms,
                delay: 600.ms,
              ),
          label: 'Payments',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.account_balance_wallet).animate().scale(
                duration: 600.ms,
                delay: 800.ms,
              ),
          label: 'Total',
        ),
      ],
    );
  }
}