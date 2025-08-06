#include <stdio.h> 
#include "zlog.h"
 
int main(int argc, char** argv)
{
    int rc;
    zlog_category_t *c;
 
    rc = zlog_init("/root/zlog.conf");
    if (rc) {
        printf("init failed\n");
        return -1;
    }
 
    c = zlog_get_category("my_cat");
    if (!c) {
        printf("get cat fail\n");
        zlog_fini();
        return -2;
    }
 
    zlog_debug(c, "debug level log");
    zlog_info(c, "info level log");
    zlog_warn(c, "warning level log");
    zlog_error(c, "error level log");
 
 
    return 0;
}
