import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/helper/svg_image_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/help_and_support/controllers/help_and_support_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpAndSupportScreen extends StatefulWidget {
  const HelpAndSupportScreen({super.key});

  @override
  State<HelpAndSupportScreen> createState() => _HelpAndSupportScreenState();
}

class _HelpAndSupportScreenState extends State<HelpAndSupportScreen> {
  @override
  void initState() {
    Get.find<HelpAndSupportController>().getPredefineFaqList();
    super.initState();
  }


  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (res,val){
        if(!res){
          if(Navigator.canPop(context)){
            Get.back();
          }else{
            Get.offAll(()=> const DashboardScreen());
          }
        }

      },
      child: SafeArea(
        top: false,
        child: Scaffold(
          body: GetBuilder<HelpAndSupportController>(builder: (helpAndSupportController) {
            return Stack(children: [
              Column(children: [
                AppBarWidget(
                    title: 'support_center'.tr, regularAppbar: true,
                  onBackPressed: (){
                    Get.back();
                  }
                ),
                const SizedBox(height: 30),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal : Dimensions.paddingSizeDefault),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Center(
                      child: FutureBuilder<String>(
                          future: loadSvgAndChangeColors(Images.helpAndSupportGraphics, Theme.of(context).primaryColor),
                          builder: (context, snapshot){
                            if (snapshot.connectionState == ConnectionState.done && snapshot.hasData) {
                              return SvgPicture.string(
                                  snapshot.data!
                              );
                            }
                            return SvgPicture.asset(Images.helpAndSupportGraphics);
                          }
                      ),
                    ),
                    SizedBox(height: MediaQuery.of(context).size.height * 0.05),

                    Text(
                      'we_love_to_hear_from_you'.tr,
                      style: textBold,
                    ),
                    const SizedBox(height: Dimensions.paddingSizeLarge),

                    InkWell(
                        onTap: ()=> _launchUrl("tel:${Get.find<SplashController>().config!.businessContactPhone!}",false),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                            color: Theme.of(context).cardColor,
                            boxShadow: [BoxShadow(color: Theme.of(context).hintColor.withValues(alpha: 0.2), blurRadius: 6, offset: Offset(0, 1))],
                          ),
                          padding: EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall, horizontal: Dimensions.paddingSizeDefault),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('call_our_customer_support'.tr, style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),
                            const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Row(children: [
                                Image.asset(Images.call, color: Theme.of(context).primaryColor, height: 14, width: 14),
                                const SizedBox(width: Dimensions.paddingSizeSmall),

                                Text(Get.find<SplashController>().config!.businessContactPhone ?? '', style: textMedium.copyWith(color: Theme.of(context).primaryColor))
                              ]),

                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Theme.of(context).primaryColor.withValues(alpha: 0.05),
                                  boxShadow: [BoxShadow(color: Theme.of(context).hintColor.withValues(alpha: 0.1), blurRadius: 6, offset: Offset(0, 1))],
                                ),
                                padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                                child: Image.asset(Images.callNewIcon, height: 16, width: 16),
                              )
                            ])
                          ]),
                        )
                    ),
                    const SizedBox(height: Dimensions.paddingSizeSmall),

                    InkWell(
                        onTap: ()=> _launchUrl("sms:${Get.find<SplashController>().config!.businessContactEmail!}",true),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                            color: Theme.of(context).cardColor,
                            boxShadow: [BoxShadow(color: Theme.of(context).hintColor.withValues(alpha: 0.2), blurRadius: 6, offset: Offset(0, 1))],
                          ),
                          padding: EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall, horizontal: Dimensions.paddingSizeDefault),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('email_us_anytime'.tr, style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),
                            const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Row(children: [
                                Icon(Icons.email, color: Theme.of(context).primaryColor, size: 14),
                                const SizedBox(width: Dimensions.paddingSizeSmall),

                                Text(Get.find<SplashController>().config!.businessContactEmail ?? '', style: textMedium.copyWith(color: Theme.of(context).primaryColor))
                              ]),

                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Theme.of(context).primaryColor.withValues(alpha: 0.05),
                                  boxShadow: [BoxShadow(color: Theme.of(context).hintColor.withValues(alpha: 0.1), blurRadius: 6, offset: Offset(0, 1))],
                                ),
                                padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                                child: Image.asset(Images.gmailIcon, height: 16, width: 16),
                              )
                            ])
                          ]),
                        )
                    ),
                    const SizedBox(height: Dimensions.paddingSizeSmall),

                    if((Get.find<SplashController>().config?.chattingSetupStatus ?? false) && Get.find<AuthController>().isLoggedIn())...[
                      Text(
                        'want_to_chat_with_us'.tr,
                        style: textBold,
                      ),
                      const SizedBox(height: Dimensions.paddingSizeSmall),

                      InkWell(
                          onTap: ()=> helpAndSupportController.createChannel(),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                              color: Theme.of(context).cardColor,
                              boxShadow: [BoxShadow(color: Theme.of(context).hintColor.withValues(alpha: 0.2), blurRadius: 6, offset: Offset(0, 1))],
                            ),
                            padding: EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall, horizontal: Dimensions.paddingSizeDefault),
                            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Text('chat_with_support'.tr, style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),

                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Theme.of(context).primaryColor.withValues(alpha: 0.05),
                                  boxShadow: [BoxShadow(color: Theme.of(context).hintColor.withValues(alpha: 0.1), blurRadius: 6, offset: Offset(0, 1))],
                                ),
                                padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                                child: Image.asset(Images.chatIcon, height: 16, width: 16),
                              )
                            ]),
                          )
                      ),
                    ]

                  ]),
                )

              ]),

            ]);
          }),
        ),
      ),
    );
  }
}

final Uri params = Uri(
  scheme: 'mailto',
  path: Get.find<SplashController>().config?.businessContactEmail,
  query: 'subject=support Feedback&body=',
);


Future<void> _launchUrl(String url, bool isMail) async {
  if (!await launchUrl(Uri.parse(isMail? params.toString() : url))) {
    throw 'Could not launch $url';
  }
}
