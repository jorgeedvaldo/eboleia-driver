import 'package:image_picker/image_picker.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';

abstract class ChatServiceInterface {

  Future<dynamic> createChannel(String userId,String tripId);
  Future<dynamic> getChannelList(int offset);
  Future<dynamic> getConversation(String channelId,int offset);
  Future<dynamic> sendMessage(String message,String channelID, String tripId,  List<MultipartBody> file, XFile? otherFile);
  Future<dynamic> findChannelRideStatus(String channelId);
}