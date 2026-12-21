# Case File 6: Native Lib

Someone on mobile decided a native library would be "harder to crack"
than a Java check, so the license gate moved into C and got compiled
straight into the APK. It never occurred to them that moving the
problem out of Java doesn't un-ship it -- objdump doesn't care what
language compiled the function it's disassembling.
