import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:doyel_live/app/modules/auth/controllers/auth_controller.dart';
import 'package:doyel_live/app/modules/messenger/controllers/messenger_controller.dart';
import 'package:doyel_live/app/modules/messenger/views/messages/message_view.dart';

class ChatListWidget extends StatefulWidget {
  const ChatListWidget({Key? key}) : super(key: key);

  @override
  _ChatListWidgetState createState() => _ChatListWidgetState();
}

class _ChatListWidgetState extends State<ChatListWidget> {
  final AuthController _authController = Get.find();
  final MessengerController _messengerController = Get.find();

  @override
  void initState() {
    super.initState();
    _messengerController.setClearLastMessages();
    
    // safe access to user uid
    final uid = _authController.profile.value.user?.uid;
    if (uid != null) {
      _messengerController.tryToFetchLastChatessages(uid: uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final uid = _authController.profile.value.user?.uid;
      
      if (uid == null) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, size: 60, color: Colors.grey),
              SizedBox(height: 10),
              Text(
                'Please login to see messages',
                style: TextStyle(color: Colors.grey, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        );
      }

      return NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollEndNotification &&
              notification.metrics.extentBefore == 0) {
            _messengerController.loadLastMessagesMoreData(uid: uid);
          }
          return false;
        },
        child: Material(
          textStyle: const TextStyle(color: Colors.black),
          color: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_messengerController.loadingLastMessageList.value)
                  Center(
                    child: SpinKitCircle(
                      color: Theme.of(context).primaryColor,
                      size: 50.0,
                    ),
                  ),
                _messengerController.listLastMessage.isEmpty
                    ? const Expanded(
                        child: Center(
                          child: Text(
                            'No Message',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      )
                    : Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.only(top: 8),
                          itemCount: _messengerController.listLastMessage.length,
                          itemBuilder: (context, index) {
                            var message = _messengerController.listLastMessage.elementAt(index);
                            return GestureDetector(
                              onLongPress: () {
                                Get.defaultDialog(
                                    title: 'Delete Chat',
                                    content: const Text('Do you want to delete this conversation?'),
                                    confirmTextColor: Colors.white,
                                    onCancel: () => Get.back(),
                                    onConfirm: () async {
                                      await _messengerController.tryToDeleteChatMessage(data: {
                                        'action': 'last_message',
                                        'chat_id': message['chat_id'],
                                        'user_id': message['user_id'],
                                      }).then((value) => Get.back());
                                    });
                              },
                              child: chatItem(
                                message: message,
                                authController: _authController,
                                messengerController: _messengerController,
                              ),
                            );
                          },
                          separatorBuilder: (context, index) => const SizedBox(height: 10),
                        ),
                      ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

Widget chatItem({
  required dynamic message,
  required AuthController authController,
  required MessengerController messengerController,
}) {
  final chatId = message['chat_id'];
  int peerUserId = 0;
  
  final myUid = authController.profile.value.user?.uid;
  if (myUid != null) {
    try {
      List<String> ids = message['chat_id'].toString().split('_');
      if (ids[0] == myUid.toString()) {
        peerUserId = int.parse(ids[1]);
      } else {
        peerUserId = int.parse(ids[0]);
      }
    } catch (e) {
      peerUserId = 0;
    }
  }

  String? peerUserImageUrl = message['profile_image'];
  String peerUsername = message['full_name'] ?? "User";

  return Card(
    margin: EdgeInsets.zero,
    elevation: 2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
    child: InkWell(
      onTap: () {
        if (peerUserId == 0) return;
        dynamic profile = {
          'profile_image': peerUserImageUrl,
          'full_name': peerUsername,
          'user': {'uid': peerUserId},
        };
        Get.to(() => MessagesView(
              profile: profile,
              chatId: chatId,
              isShowInLive: false,
            ));
      },
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(children: [
          SizedBox(
            width: 50,
            height: 50,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade200, width: 1),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(25),
                    child: (peerUserImageUrl == null || peerUserImageUrl.isEmpty)
                        ? Image.asset('assets/others/person.jpg', fit: BoxFit.cover)
                        : CachedNetworkImage(
                            imageUrl: peerUserImageUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                            errorWidget: (context, url, error) => Image.asset('assets/others/person.jpg', fit: BoxFit.cover),
                          ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.circle, color: Colors.green, size: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  peerUsername,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                const SizedBox(height: 4),
                Text(
                  lastMessage(authController: authController, recentMessage: message),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          Text(
            message['datetime'] == null
                ? ""
                : DateFormat('hh:mm a').format(DateTime.parse(message['datetime']).toLocal()),
            style: const TextStyle(color: Colors.grey, fontSize: 11),
          ),
        ]),
      ),
    ),
  );
}

String lastMessage({
  required dynamic recentMessage,
  required AuthController authController,
}) {
  String message = '';
  String messageType = recentMessage['type'] ?? "text";
  final myUid = authController.profile.value.user?.uid;

  if (messageType == "text") {
    message = (myUid != null && recentMessage['sender_id'] == myUid)
        ? "Me: ${recentMessage['message']}"
        : "${recentMessage['message']}";
  } else if (messageType == "image") {
    message = "Sent an image";
  } else if (messageType == "voice message") {
    message = "Sent a voice message";
  } else {
    message = recentMessage['message']?.toString() ?? "";
  }
  return message;
}
