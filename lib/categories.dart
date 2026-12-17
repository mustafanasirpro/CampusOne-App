import 'package:material_ui/material_ui.dart';

// The same form and list screen are reused for all these sections.
class CampusCategory {
  final String key;
  final String title;
  final String hint;
  final String extraLabel;
  final IconData icon;

  const CampusCategory(
      this.key, this.title, this.hint, this.extraLabel, this.icon);
}

const categories = [
  CampusCategory('notes', 'Study Notes', 'Share your study notes',
      'Subject / Course', Icons.menu_book_outlined),
  CampusCategory('questions', 'Student Q&A', 'Ask and answer questions',
      'Subject / Course', Icons.forum_outlined),
  CampusCategory('marketplace', 'Marketplace', 'Buy and sell on campus',
      'Price (e.g. Rs. 500)', Icons.storefront_outlined),
  CampusCategory('lost_found', 'Lost & Found', 'Find missing items',
      'Location / Status', Icons.search_outlined),
  CampusCategory('events', 'Campus Events', 'See what is happening',
      'Date / Venue', Icons.event_outlined),
  CampusCategory('internships', 'Internships', 'Explore opportunities',
      'Company / Deadline', Icons.work_outline),
];

CampusCategory getCategory(String key) =>
    categories.firstWhere((item) => item.key == key);

// Short labels keep the screen and viva explanation easy.
String? closingLabel(String category) {
  switch (category) {
    case 'questions':
      return 'Solved';
    case 'lost_found':
      return 'Recovered';
    case 'marketplace':
      return 'Sold';
    case 'events':
      return 'Completed';
    case 'internships':
      return 'Filled';
    default:
      return null;
  }
}

String? actionKey(String category) {
  switch (category) {
    case 'notes':
      return 'bookmark';
    case 'marketplace':
      return 'interest';
    case 'events':
      return 'attending';
    case 'internships':
      return 'saved';
    default:
      return null;
  }
}

String actionText(String category, bool active) {
  switch (category) {
    case 'notes':
      return active ? 'Remove saved note' : 'Save note';
    case 'marketplace':
      return active ? 'Remove interest' : 'I am interested';
    case 'events':
      return active ? 'Cancel RSVP' : 'I will attend';
    case 'internships':
      return active ? 'Remove from saved' : 'Save opportunity';
    default:
      return '';
  }
}
