# Room creates its generated *_Impl database classes via reflection
# (Class.forName(...).newInstance()). AGP 9 runs R8 in full mode, where a bare
# "-keep class" no longer keeps the no-arg constructor, so R8 stripped
# WorkDatabase_Impl.<init>() and WorkManager crashed on app start
# ("Failed to create an instance of class androidx.work.impl.WorkDatabase").
# WorkManager is pulled in by flutter_downloader and initialized by androidx.startup.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
