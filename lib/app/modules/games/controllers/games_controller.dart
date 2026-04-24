import 'package:get/get.dart';

class GamesController extends GetxController {
  final poolDiamonds = 1400.obs;

  void updatePool(int amount) {
    poolDiamonds.value += amount;
  }

  void setPool(int amount) {
    poolDiamonds.value = amount;
  }
}
