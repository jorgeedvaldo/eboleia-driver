import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_pop_scope_widget.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/chat/controllers/chat_controller.dart';
import 'package:ride_sharing_user_app/features/chat/widgets/message_bubble_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/no_data_widget.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';

class MessageScreen extends StatefulWidget {
  final String channelId;
  final String tripId;
  final String userName;
  final String bookingId;
  const MessageScreen({super.key, required this.channelId, required this.tripId, required this.userName, required this.bookingId});

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {
  ScrollController scrollController = ScrollController();
  bool _isPaginating = false;

  @override
  void initState() {
    Get.find<ChatController>().findChannelRideStatus(widget.channelId);
    Get.find<ChatController>().getConversation(widget.channelId, 1);
    Get.find<ChatController>().subscribeMessageChannel(widget.tripId, widget.bookingId);
    scrollController.addListener(_onScroll);
    super.initState();
  }

  @override
  void dispose() {
    scrollController.removeListener(_onScroll);
    scrollController.dispose();
    super.dispose();
  }

  /// List is reversed, so maxScrollExtent is the oldest (top) message.
  Future<void> _onScroll() async {
    if(_isPaginating || !scrollController.hasClients) return;
    if(scrollController.position.pixels < scrollController.position.maxScrollExtent - 50) return;

    final ChatController chatController = Get.find<ChatController>();
    final int? totalSize = chatController.messageModel?.totalSize;
    final int offset = int.tryParse(chatController.messageModel?.offset?.toString() ?? '') ?? 1;
    if(totalSize == null || offset >= (totalSize / 10).ceil()) return;

    setState(() => _isPaginating = true);
    await chatController.getConversation(widget.channelId, offset + 1);
    if(mounted) setState(() => _isPaginating = false);
  }

  String _formatRecordingDuration(Duration duration) {
    final int minutes = duration.inMinutes;
    final int seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: CustomPopScopeWidget(
        child: Scaffold(
          body:  GetBuilder<ChatController>(builder: (messageController){
            return Column(children: [
              AppBarWidget(title: '${'chat_with'.tr} ${widget.userName}', regularAppbar: true),

              (messageController.messageModel != null && messageController.messageModel!.data != null) ?
              messageController.messageModel!.data!.isNotEmpty ?
              Expanded(child: ListView.builder(
                controller: scrollController,
                reverse: true,
                padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
                itemCount: messageController.messageModel!.data!.length + (_isPaginating ? 1 : 0),
                itemBuilder: (BuildContext context, int index) {
                  if(index == messageController.messageModel!.data!.length){
                    return Center(child: Padding(
                      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                      child: SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0),
                    ));
                  }
                  if(index !=0){
                    return ConversationBubbleWidget(
                      message: messageController.messageModel!.data![index],
                      previousMessage: messageController.messageModel!.data![index-1],
                      index: index,length: messageController.messageModel!.data!.length,
                    );
                  }else{
                    return ConversationBubbleWidget(
                      message: messageController.messageModel!.data![index],
                      index: index, length: messageController.messageModel!.data!.length,
                    );
                  }
                },
              )) :
              const Expanded(child: NoDataWidget(title: 'no_message_found',)) :
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center, children: [
                  SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0),
              ],
              )),

              messageController.pickedImageFile != null && messageController.pickedImageFile!.isNotEmpty ?
              Container(
                height: 90, width: Get.width,
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemBuilder: (context,index){
                      return  Stack(children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                            child: SizedBox(
                              height: 80, width: 80,
                              child: Image.file(
                                File(messageController.pickedImageFile![index].path),
                                fit: BoxFit.cover,
                                cacheWidth: (80 * MediaQuery.devicePixelRatioOf(context)).round(),
                              ),
                            ),
                          ),
                        ),

                        PositionedDirectional(end: 5,
                          child: IconTapTargetWidget(
                            label: 'close'.tr,
                            child: const Icon(Icons.cancel_outlined, color: Colors.red),
                            onTap: () => messageController.pickMultipleImage(true,index: index),
                          ),
                        ),
                      ]);
                    },
                    itemCount: messageController.pickedImageFile!.length,
                ),
              ) :
              const SizedBox(),

              messageController.otherFile != null ?
              Stack(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraLarge), height: Dimensions.scaled(25),
                  child: Text(messageController.otherFile!.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),

                PositionedDirectional(top: 0, end: 0,
                  child: IconTapTargetWidget(
                    label: 'close'.tr,
                    child: const Icon(Icons.cancel_outlined, color: Colors.red),
                    onTap: () => messageController.pickOtherFile(true),
                  ),
                ),
              ]) :
              const SizedBox(),

              Padding(
                padding: const EdgeInsets.only(
                  left: Dimensions.paddingSizeDefault,
                  right: Dimensions.paddingSizeDefault,
                  bottom: Dimensions.paddingSizeDefault,
                ),
                child: Divider(color: Theme.of(context).hintColor.withValues(alpha: 0.15)),
              ),

              /// Message Send field here.

              messageController.channelRideStatus ?
              messageController.isRecordingVoice ?
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: Dimensions.paddingSizeSmall, bottom: Dimensions.paddingSizeExtraLarge),
                  child: IconTapTargetWidget(
                    label: 'delete'.tr,
                    onTap: () => messageController.cancelVoiceRecording(),
                    child: const Icon(Icons.delete_outline, color: Colors.red, size: 26),
                  ),
                ),

                Expanded(child: Container(
                  height: 45,
                  margin: const EdgeInsets.only(
                    left: Dimensions.paddingSizeSmall,
                    right: Dimensions.paddingSizeSmall, bottom: Dimensions.paddingSizeExtraLarge,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                  decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).primaryColor),
                    color: Theme.of(context).cardColor,
                    borderRadius: const BorderRadius.all(Radius.circular(100)),
                  ),
                  child: GetBuilder<ChatController>(id: 'recording', builder: (messageController) => Row(children: [
                    Text(
                      _formatRecordingDuration(messageController.recordingDuration),
                      style: textMedium.copyWith(
                        fontSize: Dimensions.fontSizeSmall,
                        color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(width: Dimensions.paddingSizeSmall),

                    Expanded(child: ClipRect(child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: messageController.waveformLevels.map((level) => Container(
                        width: 3, height: 6 + (level * 22),
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      )).toList(),
                    ))),
                  ])),
                )),

                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).primaryColor),
                    color: Theme.of(context).primaryColor,
                    borderRadius: const BorderRadius.all(Radius.circular(50)),
                  ),
                  margin: EdgeInsetsDirectional.only(
                    bottom: Dimensions.paddingSizeExtraLarge,
                    end: Dimensions.paddingSizeDefault,
                  ),
                  padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                  child: IconTapTargetWidget(
                    label: 'send'.tr,
                    onTap: () => messageController.stopAndSendVoiceRecording(widget.channelId, widget.tripId),
                    child: Image.asset(
                      Images.sendMessage,
                      width: Dimensions.iconSizeMedium,
                      height: Dimensions.iconSizeMedium,
                      color: Theme.of(context).cardColor,
                    ),
                  ),
                ),
              ]) :
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Expanded(child: Container(
                  margin: const EdgeInsets.only(
                    left: Dimensions.paddingSizeSmall,
                    right: Dimensions.paddingSizeSmall, bottom: Dimensions.paddingSizeExtraLarge,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).primaryColor),
                    color: Theme.of(context).cardColor,
                    borderRadius: const BorderRadius.all(Radius.circular(100)),
                  ),
                  child: Form(
                    key: messageController.conversationKey,
                    child: Row(children: [
                      const SizedBox(width: Dimensions.paddingSizeDefault),

                      Expanded(child: TextField(
                        cursorColor: Theme.of(context).primaryColor,
                        minLines: 1,
                        controller: messageController.conversationController,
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
                        onChanged: (String newText) => messageController.update(),
                      )),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                        child: IconTapTargetWidget(
                          label: 'attach_file'.tr,
                          onTap: () => messageController.pickMultipleImage(false),
                          child: Image.asset(
                            height: 20,width: 20,
                            Images.pickImage,
                            color: Get.isDarkMode ?
                            Colors.white.withValues(alpha: 0.5) : Colors.black.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    ]),
                  ),
                )),

                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).primaryColor),
                    color: Theme.of(context).primaryColor,
                    borderRadius: const BorderRadius.all(Radius.circular(50)),
                  ),
                  margin: EdgeInsetsDirectional.only(
                      bottom: Dimensions.paddingSizeExtraLarge,
                      end: Dimensions.paddingSizeDefault,
                  ),
                  padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                  child: messageController.isLoading ?
                  SizedBox(
                    height: 20, width: 20,
                    child: Center(child: SpinKitCircle(
                      color: Theme.of(context).cardColor, size: 20,
                    )),
                  ) :
                  messageController.isSending ?
                  SpinKitCircle(color: Theme.of(context).cardColor, size: 20) :
                  messageController.isPickedImage ?
                  SpinKitCircle(color: Theme.of(context).primaryColor, size: 20) :
                  (Get.find<SplashController>().config?.voiceChatIsEnable == true
                      && messageController.conversationController.text.trim().isEmpty
                      && messageController.pickedImageFile!.isEmpty
                      && messageController.otherFile == null) ?
                  IconTapTargetWidget(
                    label: 'record_voice'.tr,
                    onTap: () => messageController.startVoiceRecording(),
                    child: Icon(Icons.mic_none_rounded, color: Theme.of(context).cardColor, size: Dimensions.iconSizeMedium),
                  ) :
                  IconTapTargetWidget(
                    label: 'send'.tr,
                    onTap: (){
                      if(messageController.conversationController.text.trim().isEmpty
                          && messageController.pickedImageFile!.isEmpty
                          && messageController.otherFile==null){
                        showCustomSnackBar('write_something'.tr, isError: true);
                      }
                      else if(messageController.conversationKey.currentState!.validate()){
                        messageController.sendMessage(widget.channelId, widget.tripId);
                      }
                      messageController.conversationController.clear();

                    },
                    child: Image.asset(
                      Images.sendMessage,
                      width: Dimensions.iconSizeMedium,
                      height: Dimensions.iconSizeMedium,
                      color: Theme.of(context).cardColor,
                    ),
                  ),
                )
                ]) :
              SizedBox(height: 50,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                  decoration: BoxDecoration(
                    color: Theme.of(context).hintColor.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.block),
                    const SizedBox(width: Dimensions.paddingSizeExtraSmall),

                    Flexible(child: Text("you_could't_replay_you_have_no_trip".tr)),
                  ]),
                ),
              ),
            ]);
          }),
        ),
      ),
    );
  }
}
