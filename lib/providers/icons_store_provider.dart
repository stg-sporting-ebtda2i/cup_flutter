import 'package:material_ui/material_ui.dart';
import 'package:piehme_cup_flutter/models/card_icon.dart';
import 'package:piehme_cup_flutter/services/icons_service.dart';

class IconsStoreProvider with ChangeNotifier {

  List<CardIcon> _items = <CardIcon>[];

  List<CardIcon> get items => _items;

  Future<void> loadStore() async {
    _items = await IconsService.getStoreIcons();
    notifyListeners();
  }

}