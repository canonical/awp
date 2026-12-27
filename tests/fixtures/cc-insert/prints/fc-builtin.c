int ext1(int x) __attribute__((FC_BUILTIN));
int ext3(int x) __attribute__((__FC_BUILTIN));
int ext4(int x) __attribute__((FC_BUILTIN__));
/*@ exits \false; */
int c1(int x) { return ext1(x) + ext3(x) + ext4(x); }
