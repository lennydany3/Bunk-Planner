import 'package:bunk_planner/services/link_service.dart';

class FakeLinks implements LinkService {
  final opened = <String>[];
  bool works = true;

  @override
  Future<bool> open(String url) async {
    opened.add(url);
    return works;
  }
}
