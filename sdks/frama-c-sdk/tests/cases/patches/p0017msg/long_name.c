/* Test 9: a function name long enough that the message wraps. */
int ext_a_function_name_long_enough_that_the_message_of_frama_c_wraps_over_lines(int x);
/*@ ensures \true; */
int caller(int x) { return ext_a_function_name_long_enough_that_the_message_of_frama_c_wraps_over_lines(x); }
