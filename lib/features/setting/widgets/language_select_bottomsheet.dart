import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/localization/language_flag_widget.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';

class LanguageSelectBottomSheet extends StatelessWidget {
  const LanguageSelectBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<LocalizationController>(builder: (localizationController){
      return PopScope(onPopInvokedWithResult: (didPop, val){
        localizationController.setInitialIndex();
      },
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Container(width: double.infinity,padding: const EdgeInsets.all(Dimensions.paddingSizeExtraLarge),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const SizedBox(),

                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: Dimensions.paddingSizeLarge),
                    child: Image.asset(Images.smallIcon,height: 10,width: 40 ),
                  ),

                  IconTapTargetWidget(
                    label: 'close'.tr,
                    onTap: ()=> Get.back(),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).hintColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(50),
                      ),
                      padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),

                      child: Image.asset(Images.crossIcon,height: 10,width: 10),
                    ),
                  ),
                ]),
                const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                Text('select_language'.tr,style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge),),

                const SizedBox(height: Dimensions.paddingSizeSmall,),
                Text('choose_your_language_to_processed'.tr,style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),

                const SizedBox(height: Dimensions.paddingSizeLarge),
                ListView.builder(
                  itemCount: localizationController.availableLanguages.length,
                  shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (context, index){
                    return InkWell(onTap: (){
                      localizationController.setSelectIndex(index);
                    },
                      child: Container(
                        decoration: BoxDecoration(
                            color: localizationController.selectIndex == index ? Theme.of(context).primaryColor.withValues(alpha:0.05) : null,
                            borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                            border: localizationController.selectIndex == index ? Border.all(width: 0.5,color: Theme.of(context).primaryColor.withValues(alpha: 0.2)) : null
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(children: [
                            LanguageFlagWidget(language: localizationController.availableLanguages[index]),
                            const SizedBox(width:Dimensions.paddingSizeExtraSmall),

                            Flexible(child: Text(
                              localizationController.availableLanguages[index].displayLabel,
                              style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault),
                            )),
                          ]),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: Dimensions.paddingSizeDefault),

                ButtonWidget(
                  buttonText: 'update'.tr,
                  backgroundColor: Theme.of(context).primaryColor,
                  onPressed: (){
                    localizationController.setLanguage(localizationController.selectedLanguage);
                    Get.back();
                  },
                )
              ]),
            ),
          ),
        ),
      );
    });
  }
}
