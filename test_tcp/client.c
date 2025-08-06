#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <pthread.h>
#include <netinet/in.h>
#include <sys/socket.h>
#include <arpa/inet.h>
#include <sys/time.h>

#define SERVER_IP "127.0.0.1"
#define SERVER_PORT 9000
#define PACKET_SIZE 64
#define DURATION 10  // seconds
#define MAX_THREADS 8

typedef struct {
    int thread_id;
    long sent_packets;
} thread_arg_t;

volatile int running = 1;

void *send_thread(void *arg) {
    thread_arg_t *targ = (thread_arg_t *)arg;

    int sockfd = socket(AF_INET, SOCK_STREAM, 0);
    if (sockfd < 0) {
        perror("socket");
        pthread_exit(NULL);
    }

    // 设置发送缓冲区大小
    int sndbuf_size = 4 * 1024 * 1024;
    setsockopt(sockfd, SOL_SOCKET, SO_SNDBUF, &sndbuf_size, sizeof(sndbuf_size));

    struct sockaddr_in servaddr = {
        .sin_family = AF_INET,
        .sin_port = htons(SERVER_PORT),
    };
    inet_pton(AF_INET, SERVER_IP, &servaddr.sin_addr);

    if (connect(sockfd, (struct sockaddr *)&servaddr, sizeof(servaddr)) < 0) {
        perror("connect");
        close(sockfd);
        pthread_exit(NULL);
    }

    char buffer[PACKET_SIZE] = {0};
    long local_count = 0;

    while (running) {
        ssize_t sent = send(sockfd, buffer, PACKET_SIZE, 0);
        if (sent < 0) {
            perror("send");
            break;
        }
        local_count++;
    }

    targ->sent_packets = local_count;
    close(sockfd);
    return NULL;
}

int main(int argc, char *argv[]) {
    int num_threads = 4;
    if (argc == 2)
        num_threads = atoi(argv[1]);
    if (num_threads <= 0 || num_threads > MAX_THREADS)
        num_threads = 4;

    pthread_t threads[MAX_THREADS];
    thread_arg_t args[MAX_THREADS] = {0};

    setbuf(stdout, NULL);  // 禁用 stdout 缓冲

    printf("Starting %d threads for %d seconds...\n", num_threads, DURATION);

    struct timeval start, end;
    gettimeofday(&start, NULL);

    // 启动线程
    for (int i = 0; i < num_threads; i++) {
        args[i].thread_id = i;
        pthread_create(&threads[i], NULL, send_thread, &args[i]);
    }

    // 等待时间到
    sleep(DURATION);
    running = 0;

    long total_sent = 0;
    for (int i = 0; i < num_threads; i++) {
        pthread_join(threads[i], NULL);
        total_sent += args[i].sent_packets;
    }

    gettimeofday(&end, NULL);
    double elapsed = (end.tv_sec - start.tv_sec) + (end.tv_usec - start.tv_usec) / 1e6;

    printf("Total packets sent: %ld in %.2f seconds\n", total_sent, elapsed);
    printf("Average PPS: %.2f\n", total_sent / elapsed);

    return 0;
}

