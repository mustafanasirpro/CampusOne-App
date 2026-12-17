import 'package:flutter_test/flutter_test.dart';
import 'package:campusone_simple/categories.dart';

void main() {
  test('six campus categories are present', () {
    expect(categories.length, 6);
    expect(getCategory('questions').title, 'Student Q&A');
    expect(getCategory('notes').title, 'Study Notes');
    expect(closingLabel('questions'), 'Solved');
    expect(closingLabel('lost_found'), 'Recovered');
    expect(actionKey('notes'), 'bookmark');
    expect(actionKey('events'), 'attending');
  });
}
