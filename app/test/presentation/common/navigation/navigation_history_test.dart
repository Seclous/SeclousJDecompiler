import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/presentation/common/navigation/navigation_history.dart';

void main() {
  test('starts at the initial entry without back or forward', () {
    final history = NavigationHistory('a');
    expect(history.current, 'a');
    expect(history.canGoBack, isFalse);
    expect(history.canGoForward, isFalse);
    expect(history.back(), isNull);
    expect(history.forward(), isNull);
    expect(history.current, 'a');
  });

  test('push, back and forward move through the entries', () {
    final history = NavigationHistory('a')
      ..push('b')
      ..push('c');
    expect(history.back(), 'b');
    expect(history.back(), 'a');
    expect(history.canGoBack, isFalse);
    expect(history.forward(), 'b');
    expect(history.canGoForward, isTrue);
    expect(history.forward(), 'c');
    expect(history.canGoForward, isFalse);
  });

  test('a push after going back drops the forward entries', () {
    final history = NavigationHistory('a')
      ..push('b')
      ..push('c')
      ..back()
      ..push('d');
    expect(history.current, 'd');
    expect(history.canGoForward, isFalse);
    expect(history.back(), 'b');
  });

  test('replace changes only the current entry', () {
    final history = NavigationHistory('a')
      ..push('b')
      ..replace('b2');
    expect(history.current, 'b2');
    expect(history.back(), 'a');
    expect(history.forward(), 'b2');
  });

  test('keeps at most maxEntries, dropping the oldest', () {
    final history = NavigationHistory(0);
    for (var i = 1; i <= NavigationHistory.maxEntries + 10; i++) {
      history.push(i);
    }
    var steps = 0;
    while (history.back() != null) {
      steps++;
    }
    expect(steps, NavigationHistory.maxEntries - 1);
    expect(history.current, 11);
  });

  test('past lists the entries before the current one, most recent first', () {
    final history = NavigationHistory('a')
      ..push('b')
      ..push('c')
      ..back();
    expect(history.past, ['a']);
    history.forward();
    expect(history.past, ['b', 'a']);
  });
}
