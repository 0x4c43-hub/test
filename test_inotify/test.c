#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/inotify.h>
#include <sys/epoll.h>

#define MAX_EVENTS 10
#define EVENT_SIZE (sizeof(struct inotify_event))
#define BUF_LEN (MAX_EVENTS * (EVENT_SIZE + 16))

int main(int argc, char *argv[]) {
    int epoll_fd, inotify_fd, wd;
    int num_events, i;
    struct epoll_event event, events[MAX_EVENTS];
    char buffer[BUF_LEN];

    if (argc < 2) {
        fprintf(stderr, "Usage: %s <directory1> <directory2> ... <directoryN>\n", argv[0]);
        return 1;
    }

    // 创建 epoll 实例
    epoll_fd = epoll_create1(0);
    if (epoll_fd == -1) {
        perror("epoll_create");
        return 1;
    }

    // 创建 inotify 实例
    inotify_fd = inotify_init();
    if (inotify_fd == -1) {
        perror("inotify_init");
        return 1;
    }

    // 添加监视目录到 inotify
    for (i = 1; i < argc; ++i) {
        wd = inotify_add_watch(inotify_fd, argv[i], IN_ACCESS | IN_OPEN | IN_CLOSE );
        if (wd == -1) {
            perror("inotify_add_watch");
            return 1;
        }

        // 将 inotify 文件描述符添加到 epoll 实例中
        event.events = EPOLLIN;
        event.data.fd = inotify_fd;
        if (epoll_ctl(epoll_fd, EPOLL_CTL_ADD, inotify_fd, &event) == -1) {
            perror("epoll_ctl");
            return 1;
        }
    }

    printf("Monitoring directories:\n");
    for (i = 1; i < argc; ++i) {
        printf("- %s\n", argv[i]);
    }

    FILE *output_file = fopen("new_files.log", "a");
    if (output_file == NULL) {
        perror("fopen");
        return 1;
    }

    // 监听事件循环
    while (1) {
        num_events = epoll_wait(epoll_fd, events, MAX_EVENTS, -1);
        if (num_events == -1) {
            perror("epoll_wait");
            return 1;
        }

        for (i = 0; i < num_events; ++i) {
            if (events[i].data.fd == inotify_fd) {
                int length = read(inotify_fd, buffer, BUF_LEN);
                if (length == -1) {
                    perror("read");
                    return 1;
                }

                i = 0;
                while (i < length) {
                    struct inotify_event *event = (struct inotify_event *) &buffer[i];
                    if (event->mask & IN_ACCESS ) {
                        fprintf(output_file, "access New file: %s at %ld\n", event->name, time(NULL));
                        fflush(output_file);
                    }
                    if (event->mask & IN_OPEN ) {
                        fprintf(output_file, "open New file: %s at %ld\n", event->name, time(NULL));
                        fflush(output_file);
                    }
                    if (event->mask & IN_CLOSE ) {
                        fprintf(output_file, "close New file: %s at %ld\n", event->name, time(NULL));
                        fflush(output_file);
                    }
                    i += EVENT_SIZE + event->len;
                }
            }
        }
    }

    fclose(output_file);
    close(epoll_fd);
    close(inotify_fd);

    return 0;
}