import 'package:flutter_test/flutter_test.dart';
import 'package:quanlybe/core/pin_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  late DateTime clock;
  late PinStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    clock = DateTime(2026, 12, 17);
    store = PinStore(prefs, now: () => clock);
  });

  test('chỉ nhận đúng PIN và không lưu PIN gốc', () async {
    expect(store.hasPin, isFalse);
    await store.setPin('2580');
    expect(store.hasPin, isTrue);
    expect(await store.checkPin('0000'), isFalse);
    expect(await store.checkPin('2580'), isTrue);
    expect(prefs.getString('pin'), isNot(contains('2580')));
  });

  test('sai năm lần thì phải chờ, kể cả khi sau đó nhập đúng', () async {
    await store.setPin('2580');
    for (var i = 0; i < 5; i++) {
      await store.checkPin('1111');
    }
    expect(store.lockedFor, const Duration(minutes: 1));
    expect(await store.checkPin('2580'), isFalse);
    clock = clock.add(const Duration(minutes: 1));
    expect(await store.checkPin('2580'), isTrue);
    expect(store.lockedFor, Duration.zero);
  });

  test('mã khôi phục nhập kiểu nào cũng được', () async {
    final code = await store.createRecoveryCode();
    expect(code, matches(RegExp(r'^[A-Z2-9]{4}-[A-Z2-9]{4}$')));
    expect(await store.checkRecoveryCode(code), isTrue);
    expect(await store.checkRecoveryCode(code.toLowerCase().replaceAll('-', ' ')), isTrue);
    expect(await store.checkRecoveryCode('AAAA-AAAA'), isFalse);
  });
}
