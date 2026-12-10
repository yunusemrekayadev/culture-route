import 'package:culture_route/features/events/domain/events.dart';

class MemoryCultureStore implements CultureStore {
  Library? library;
  String? token;

  @override
  Future<Library?> readLibrary() async => library;
  @override
  Future<void> saveLibrary(Library updated) async => library = updated;
  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> saveToken(String? updated) async => token = updated;
}
