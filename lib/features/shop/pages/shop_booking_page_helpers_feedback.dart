part of 'shop_booking_page.dart';

extension _ShopBookingPageFeedback on _ShopBookingPageState {
  void _showSnackBar(String text) {
    _updateSplitState(() {
      _rangeMessage = text;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: ShopFrontendTheme.errorColor,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      ),
    );
  }
}
