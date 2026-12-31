import 'package:ride_sharing_user_app/helper/picked_image_helper.dart';
import 'package:ride_sharing_user_app/helper/file_validation_helper.dart';
import 'dart:isolate';
import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_pop_scope_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/no_data_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/paginated_list_view_widget.dart';
import 'package:ride_sharing_user_app/features/help_and_support/controllers/help_and_support_controller.dart';
import 'package:ride_sharing_user_app/features/help_and_support/widgets/admin_conversation_bubble_widget.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/helper/download_callback_helper.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';

class SupportChatScreen extends StatefulWidget {
  final String channelId;
  const SupportChatScreen({super.key, required this.channelId});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  // One downloader port per screen (previously each chat bubble registered its own under the same name).
  final ReceivePort _port = ReceivePort();

  @override
  void initState() {
    registerDownloaderPort(_port);
    _port.listen((dynamic data) {
      if (mounted) setState(() {});
    });
    if(Get.find<SplashController>().config?.driverQuestionAnswerStatus ?? false){
      Get.find<HelpAndSupportController>().updateShowFaq(true);
    }
    Get.find<HelpAndSupportController>().getConversation(widget.channelId, 1);
    super.initState();
  }

  @override
  void dispose() {
    IsolateNameServer.removePortNameMapping(downloaderPortName);
    _port.close();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    final ScrollController scrollController = ScrollController();
    return SafeArea(
      top: false,
      child: CustomPopScopeWidget(
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(tooltip: 'back'.tr, onPressed: ()=> Get.back(), icon: Icon(Icons.arrow_back_ios_outlined,color: Theme.of(context).textTheme.bodyMedium!.color)),
            title: Row(children: [
              Image.asset(Images.logo,height: 34,width: 34),
              const SizedBox(width: Dimensions.paddingSizeSmall),

              Text('admin'.tr, style: textBold.copyWith(color: Theme.of(context).textTheme.bodyMedium!.color))
            ]),
            shadowColor: Colors.grey.withValues(alpha: 0.3),
            backgroundColor: Theme.of(context).cardColor,
          ),
          body: GetBuilder<HelpAndSupportController>(builder: (helpAndSupportController){
            return Stack(children: [
              Column(children: [
                (helpAndSupportController.messageModel != null && helpAndSupportController.messageModel!.data != null) ?
                helpAndSupportController.messageModel!.data!.isNotEmpty ?
                Expanded(child: SingleChildScrollView(
                  controller: scrollController,
                  reverse: true,
                  child: Padding(
                    padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
                    child: PaginatedListViewWidget(
                      reverse: true,
                      scrollController: scrollController,
                      totalSize: helpAndSupportController.messageModel!.totalSize,
                      offset: (helpAndSupportController.messageModel != null && helpAndSupportController.messageModel!.offset != null) ?
                      int.parse(helpAndSupportController.messageModel!.offset.toString()) : null,
                      onPaginate: (int? offset) async {
                        await helpAndSupportController.getConversation(widget.channelId, offset!);
                      },

                      itemView: ListView.builder(
                        reverse: true,
                        itemCount: helpAndSupportController.messageModel!.data!.length,
                        padding: const EdgeInsets.all(0),
                        physics: const NeverScrollableScrollPhysics(),
                        shrinkWrap: true,
                        itemBuilder: (BuildContext context, int index) {
                          return AdminConversationBubbleWidget(
                            message: helpAndSupportController.messageModel!.data![index],
                            index: index, length: helpAndSupportController.messageModel!.data!.length,
                            previousMessage: index == 0 ? null : helpAndSupportController.messageModel!.data![index-1],
                            nextMessage: index == (helpAndSupportController.messageModel!.data!.length - 1) ? null : helpAndSupportController.messageModel!.data![index+1],
                          );
                        },
                      ),
                    ),
                  ),
                )) :
                const Expanded(child: NoDataWidget(title: 'start_conversation')) :
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center, children: [
                  SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0),
                ],
                )),

                Container(
                  color: (helpAndSupportController.pickedImageFile!.isNotEmpty || helpAndSupportController.documents.isNotEmpty) ?
                  Theme.of(context).primaryColor.withValues(alpha: 0.05) : null,
                  child: Column( children: [
                    const SizedBox(height: Dimensions.paddingSizeSmall),

                    helpAndSupportController.pickedImageFile != null && helpAndSupportController.pickedImageFile!.isNotEmpty ?
                    Container(
                      height: 90, width: Get.width,
                      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: helpAndSupportController.pickedImageFile!.length,
                        itemBuilder: (context,index){
                          return  Stack(children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeSmall),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                                child: SizedBox(
                                  height: 70, width: 70  ,
                                  child: Image(
                                    image: PickedImageHelper.provider(helpAndSupportController.pickedImageFile![index]),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),

                            PositionedDirectional(end: 0, top: 0,
                              child: IconTapTargetWidget(
                                label: 'close'.tr,
                                child: const Icon(Icons.cancel, color: Colors.grey),
                                onTap: () => helpAndSupportController.pickMultipleImage(true,index: index),
                              ),
                            ),
                          ]);
                        },
                      ),
                    ) :
                    const SizedBox(),

                    helpAndSupportController.documents.isNotEmpty ?
                    SizedBox(
                      height: Get.height * 0.06, width: Get.width,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: helpAndSupportController.documents.length,
                        itemBuilder: (context, index){
                          return Container(
                            padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                            margin: EdgeInsets.symmetric(horizontal:Dimensions.paddingSizeSmall),
                            color: Theme.of(context).cardColor,
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Image.asset(Images.filePreview,height: 24,width: 20),
                              const SizedBox(width: Dimensions.paddingSizeSeven),

                              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Text(helpAndSupportController.documents[index].file!.name.toString(),style: textBold.copyWith(fontSize: Dimensions.fontSizeSmall)),
                                  const SizedBox(width: Dimensions.paddingSizeSmall),

                                  IconTapTargetWidget(
                                    label: 'close'.tr,
                                    onTap: () => helpAndSupportController.removeFile(index),
                                    child: Image.asset(Images.crossIcon,height: Dimensions.paddingSizeSmall,width: Dimensions.paddingSizeSmall),
                                  )
                                ]),

                                // XFile.length() works on the web too (dart:io File does not exist there).
                                FutureBuilder<int>(
                                  future: helpAndSupportController.documents[index].file!.length(),
                                  builder: (context, snapshot) => Text(
                                    snapshot.hasData ? FileValidationHelper.formatFileSize(snapshot.data!) : '',
                                    style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha: 0.5),fontSize: Dimensions.fontSizeExtraSmall),
                                  ),
                                )
                              ]),

                            ]),
                          );
                        },
                      ),
                    ) :
                    const SizedBox(),

                    if(helpAndSupportController.documents.isNotEmpty)
                      const SizedBox(height: Dimensions.paddingSizeSmall),

                    /// Message Send field here.


                    Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                      Expanded(child: Container(
                        margin: const EdgeInsets.only(
                          left: Dimensions.paddingSizeSmall,
                          right: Dimensions.paddingSizeSmall, bottom: Dimensions.paddingSizeExtraLarge,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Theme.of(context).primaryColor.withValues(alpha: 0.25)),
                          color: Theme.of(context).cardColor,
                          borderRadius: const BorderRadius.all(Radius.circular(Dimensions.paddingSizeSmall)),
                        ),
                        child: Form(
                          key: helpAndSupportController.textKey,
                          child: Row(children: [
                            const SizedBox(width: Dimensions.paddingSizeDefault),

                            Expanded(child: TextField(
                              cursorColor: Theme.of(context).primaryColor,
                              minLines: 1,
                              controller: helpAndSupportController.conversationController,
                              textCapitalization: TextCapitalization.sentences,
                              style: textMedium.copyWith(
                                fontSize: Dimensions.fontSizeLarge,
                                color:Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha: 0.8),
                              ),
                              keyboardType: TextInputType.multiline,
                              maxLines: 2,
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: "type_here".tr,
                                hintStyle: textRegular.copyWith(
                                  color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha: 0.8),
                                  fontSize: Dimensions.fontSizeLarge,
                                ),
                              ),
                              onChanged: (String newText) {
                                helpAndSupportController.updateShowFaq(false,isUpdate: true);
                              },
                            )),

                            IconTapTargetWidget(
                              label: 'attach_file'.tr,
                              onTap: () => helpAndSupportController.pickOtherFile(),
                              child: Image.asset(
                                height: 20,width: 20,
                                Images.pickFile,
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                              child: IconTapTargetWidget(
                                label: 'attach_file'.tr,
                                onTap: () => helpAndSupportController.pickMultipleImage(false),
                                child: Image.asset(
                                  height: 20,width: 20,
                                  Images.pickImage,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                            ),
                          ]),
                        ),
                      )),

                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Theme.of(context).primaryColor.withValues(alpha: 0.25)),
                          color: Theme.of(context).cardColor,
                          borderRadius: const BorderRadius.all(Radius.circular(Dimensions.paddingSizeSmall)),
                        ),
                        margin: EdgeInsetsDirectional.only(
                          bottom: Dimensions.paddingSizeExtraLarge,
                          end: Dimensions.paddingSizeDefault,
                        ),
                        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                        child: helpAndSupportController.isLoading ?
                        SizedBox(
                          height: 20, width: 20,
                          child: Center(child: SpinKitCircle(
                            color: Theme.of(context).cardColor, size: 20,
                          )),
                        ) :
                        helpAndSupportController.isSending ?
                        SpinKitCircle(color: Theme.of(context).primaryColor, size: 20) :
                        helpAndSupportController.isPickedImage ?
                        SpinKitCircle(color: Theme.of(context).primaryColor, size: 20) :
                        IconTapTargetWidget(
                          label: 'send'.tr,
                          onTap: (){
                            if((Get.find<SplashController>().config?.driverQuestionAnswerStatus ?? false) && helpAndSupportController.conversationController.text.trim().isEmpty
                                && helpAndSupportController.documents.isEmpty && helpAndSupportController.selectedImageList.isEmpty){
                              helpAndSupportController.updateShowFaq(!helpAndSupportController.showFaqQuestions,isUpdate: true);
                            }else{
                              if(helpAndSupportController.conversationController.text.trim().isEmpty
                                  && helpAndSupportController.pickedImageFile!.isEmpty
                                  && helpAndSupportController.otherFile==null){
                                showCustomSnackBar('write_something'.tr, isError: true);
                              }
                              else if(helpAndSupportController.textKey.currentState!.validate()){
                                helpAndSupportController.sendMessage(widget.channelId, helpAndSupportController.conversationController.text);
                              }
                              helpAndSupportController.conversationController.clear();
                            }

                          },
                          child: Image.asset(
                            ((Get.find<SplashController>().config?.driverQuestionAnswerStatus ?? false) && helpAndSupportController.conversationController.text.trim().isEmpty
                                && helpAndSupportController.documents.isEmpty && helpAndSupportController.selectedImageList.isEmpty) ?
                            Images.faqImageIcon : Images.sendMessage ,
                            width: Dimensions.iconSizeMedium,
                            height: Dimensions.iconSizeMedium,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                      )
                    ])
                  ]),
                )
              ]),

              if(helpAndSupportController.showFaqQuestions)
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: Get.height * 0.1),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.all(Radius.circular(Dimensions.paddingSizeSmall)),
                            boxShadow: [BoxShadow(
                                color: Theme.of(context).hintColor.withValues(alpha: 0.1),
                                spreadRadius: 2,
                                blurRadius: 1
                            )]
                        ),
                        padding: EdgeInsets.all(Dimensions.paddingSizeDefault),
                        margin: const EdgeInsetsDirectional.only(end: Dimensions.paddingSizeDefault, start: Dimensions.paddingSizeSignUp),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          Text('faqs'.tr,style: textMedium),
                          const SizedBox(height: Dimensions.paddingSizeSmall),

                          Flexible(
                            child: ListView.separated(
                              itemCount: helpAndSupportController.predefineFawModel?.data?.length ?? 0,
                              shrinkWrap: true,
                              itemBuilder: (context, index){
                                return InkWell(
                                  onTap: (){
                                    helpAndSupportController.sendMessage(widget.channelId, helpAndSupportController.predefineFawModel?.data?[index].id ?? '',fromFaq: true);
                                    helpAndSupportController.updateShowFaq(false,isUpdate: true);
                                  },
                                  child: Container(
                                    padding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault,vertical: Dimensions.paddingSizeSmall),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.2)),
                                      borderRadius: BorderRadius.all(Radius.circular(Dimensions.paddingSizeSmall)),
                                    ),
                                    child: Text(helpAndSupportController.predefineFawModel?.data?[index].question ?? ''),
                                  ),
                                );
                              },
                              separatorBuilder: (context,index){
                                return const SizedBox(height: Dimensions.paddingSizeSmall);
                              },
                            ),
                          )

                        ]),
                      ),
                    ),
                  ),
                ),
            ]);
          }),
        ),
      ),
    );
  }
}
