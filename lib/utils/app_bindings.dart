import 'package:get/get.dart';
import '../controllers/follow_controller.dart';
import '../controllers/auth_controller.dart';
import '../controllers/home_controller.dart';
import '../controllers/notification_controller.dart';

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(AuthController(), permanent: true);
    Get.put(FollowController(), permanent: true);
    Get.put(HomeController(), permanent: true);
    Get.put(NotificationController(), permanent: true);

    // Get.lazyPut<FollowController>(() => FollowController(), fenix: true);
    // Get.lazyPut<HomeController>(() => HomeController(), fenix: true);
  }
}
