// Optional ARM64 wakeup alarm. Fallback to the bounded kernel wake lock on failure.
#include <sys/timerfd.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <stdio.h>
#include <fcntl.h>
#define MOD "/data/adb/modules/smart_wired_wireless_adb"
#define STATE "/data/adb/smart_wired_wireless_adb"
// Return on a Wi-Fi link/address notification or bounded timeout.
#include <sys/socket.h>
#include <linux/rtnetlink.h>
#include <net/if.h>
#include <poll.h>
#include <sys/prctl.h>
#include <signal.h>
static int wait_link(int seconds) {
    if (seconds < 1 || seconds > 30) return 2;
    prctl(PR_SET_PDEATHSIG,SIGTERM);
    int sock=socket(AF_NETLINK, SOCK_RAW | SOCK_CLOEXEC, NETLINK_ROUTE);
    struct sockaddr_nl addr={.nl_family=AF_NETLINK, .nl_groups=RTMGRP_LINK|RTMGRP_IPV4_IFADDR};
    if(sock<0 || bind(sock,(struct sockaddr *)&addr,sizeof(addr))) return 2;
    unsigned idx=if_nametoindex("wlan0");
    struct pollfd p={sock,POLLIN,0};
    struct timespec start,t;
    clock_gettime(CLOCK_BOOTTIME,&start);
    for (;;) {
        clock_gettime(CLOCK_BOOTTIME,&t);
        int left=seconds-(int)(t.tv_sec-start.tv_sec);
        if(left<=0 || poll(&p,1,left*1000)<=0) return 1;
        char buf[8192] __attribute__((aligned(8)));
        int size=recv(sock,buf,sizeof(buf),0);
        if(size<=0) return 2;
        for(struct nlmsghdr *h=(void*)buf; NLMSG_OK(h,size);h=NLMSG_NEXT(h,size)) {
            if(!idx) return 0;
            if((h->nlmsg_type==RTM_NEWLINK || h->nlmsg_type==RTM_DELLINK) &&
               h->nlmsg_len>=NLMSG_LENGTH(sizeof(struct ifinfomsg)) &&
               ((struct ifinfomsg *)NLMSG_DATA(h))->ifi_index==(int)idx) return 0;
            if((h->nlmsg_type==RTM_NEWADDR || h->nlmsg_type==RTM_DELADDR) &&
               h->nlmsg_len>=NLMSG_LENGTH(sizeof(struct ifaddrmsg)) &&
               ((struct ifaddrmsg *)NLMSG_DATA(h))->ifa_index==idx) return 0;
        }
    }
}
#include <sys/system_properties.h>
#include <errno.h>
// Wait for a service transition without repeatedly spawning getprop.
// USB supply is only a trigger. Shell policy still checks data enumeration.
static int wait_change(int seconds) {
    if (seconds<1 || seconds>15) return 2;
    prctl(PR_SET_PDEATHSIG,SIGTERM);
    const prop_info *pi=__system_property_find("init.svc.adbd");
    if (!pi) return 2;
    uint32_t old=__system_property_serial(pi), next;
    int fd=open("/sys/class/power_supply/usb/present",O_RDONLY|O_CLOEXEC);
    char before=0, after=0;
    if(fd>=0 && pread(fd,&before,1,0)!=1) before=0;
    struct timespec one={.tv_sec=1};
    for (int i=0; i<seconds; ++i) {
        if (__system_property_wait(pi,old,&next,&one)) return 0;
        if (before && pread(fd,&after,1,0)==1 && before!=after) return 0;
        if (!access("/dev/smart_adb_runtime/fast",F_OK) ||
            !access(MOD "/disable",F_OK) || !access(MOD "/remove",F_OK)) return 0;
    }
    return 0;
}
int main(int argc, char **argv) {
    if(argc==3 && !strcmp(argv[1],"change")) return wait_change(atoi(argv[2]));
    if(argc==3 && !strcmp(argv[1],"link")) return wait_link(atoi(argv[2]));
    if (argc != 2) return 2;
    long target = strtol(argv[1], NULL, 10);
    struct timespec ts;
    if (clock_gettime(CLOCK_BOOTTIME, &ts) || target <= ts.tv_sec || target-ts.tv_sec > 7201) return 2;
    int fd = timerfd_create(CLOCK_BOOTTIME_ALARM, TFD_CLOEXEC);
    struct itimerspec alarm = {.it_value.tv_sec = target};
    if (fd < 0 || timerfd_settime(fd, TFD_TIMER_ABSTIME, &alarm, NULL)) return 1;
    pid_t pid = fork();
    if (pid < 0) return 1;
    if (pid) {printf("%d\n", pid);return 0;}
    setsid();
    if (dup2(fd, 3) < 0) _exit(1);
    for (int i=0; i<3; i++) close(i);
    for (int i=4; i<1024; i++) close(i);
    uint64_t count;
    if (read(3, &count, sizeof(count)) != sizeof(count)) _exit(1);
    close(3);
    int sink = open("/dev/null", O_RDWR);
    if (sink != 0) _exit(1);
    dup2(0,1); dup2(0,2);
    if (!access(MOD "/disable", F_OK) || !access(MOD "/remove", F_OK)) _exit(0);
    FILE *f = fopen(STATE "/timer_uptime","r");
    long current=0;
    if (!f || fscanf(f,"%ld",&current)!=1 || current!=target) _exit(0);
    fclose(f);
    f=fopen(STATE "/deadline","r");
    if (!f || fscanf(f,"%ld",&current)!=1 || current<=0) _exit(0);
    fclose(f);
    f=fopen("/sys/power/wake_lock","w");
    if(f){fprintf(f,"smart_adb_expiry 20000000000\n");fclose(f);}
    execl("/system/bin/sh","sh",MOD "/control.sh","tick","wifi",(char*)0);
    return 1;
}
