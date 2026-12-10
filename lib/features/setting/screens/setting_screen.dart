import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_asset_image_widget.dart';
import 'package:ride_sharing_user_app/features/setting/widgets/language_select_bottomsheet.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/features/setting/widgets/theme_change_widget.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/setting/controllers/setting_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';

class SettingScreen extends StatefulWidget {
  const SettingScreen({super.key});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {

  @override
  void initState() {
    Get.find<LocalizationController>().setInitialIndex();
    super.initState();
  }


  @override
  Widget build(BuildContext context) {
    final String languageName = Get.find<LocalizationController>().currentLanguage.languageName;
    return SafeArea(
      top: false,
      child: Scaffold(
        appBar: AppBarWidget(title: 'setting'.tr, regularAppbar: true),
        body: GetBuilder<SettingController>(builder: (settingController) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeLarge),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault,
                  vertical: Dimensions.paddingSize,
                ),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Dimensions.paddingSize),
                    border: Border.all(color: Theme.of(context).hintColor, width: .5)
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [
                    CustomAssetImageWidget(Images.languageSetting, color: Theme.of(context).primaryColor),

                    const SizedBox(width: Dimensions.paddingSizeLarge),
                    Text('language'.tr, style: textRegular.copyWith(fontSize: Dimensions.fontSizeLarge,
                      color: Theme.of(context).textTheme.bodyMedium!.color,
                    )),
                  ]),

                  InkWell(
                    onTap: (){
                      showModalBottomSheet(isDismissible: false, enableDrag: false,
                        backgroundColor: Theme.of(context).cardColor, context: context , builder: (context){
                          return const LanguageSelectBottomSheet();
                        },
                      );
                    },
                    child: Row(children: [
                      Text(languageName, style: textRegular.copyWith(fontSize: Dimensions.fontSizeLarge)),

                      const SizedBox(width: Dimensions.paddingSizeExtraSmall,),
                      Icon(Icons.arrow_forward_ios_outlined,size: Dimensions.fontSizeLarge,)
                    ]),
                  ),

                ]),
              ),
              const SizedBox(height: Dimensions.paddingSize),

              Container(
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Dimensions.paddingSize),
                    border: Border.all(color: Theme.of(context).hintColor, width: .5)
                ),
                // System default / light / dark (the old switch had no "follow the system" option).
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ListTile(
                    title: Text('theme'.tr,style: textRegular.copyWith(
                      color: Theme.of(context).textTheme.bodyMedium!.color,
                    )),
                    leading: CustomAssetImageWidget(Images.themeLogo, width: 20, color: Theme.of(context).primaryColor),
                  ),

                  const ThemeChangeWidget(),
                ]),
              ),
            ]),
          );
        }),
      ),
    );
  }
}
