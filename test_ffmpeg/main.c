#define _GNU_SOURCE
#include <sched.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <setjmp.h>
#include <dirent.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <fcntl.h>
#include <unistd.h>
#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
#include <libavutil/imgutils.h>
#include <libavutil/frame.h>

jmp_buf env;

int decode_stream(AVFormatContext *formatContext, int streamIndex, AVCodecContext *codecContext) {
    AVPacket packet;

    AVFrame *frame = av_frame_alloc();
    if (!frame) {
        //printf("Could not allocate frame.\n");
        return -1;
    }

    while (av_read_frame(formatContext, &packet) >= 0) {
        if (packet.stream_index == streamIndex) {
            int ret = avcodec_send_packet(codecContext, &packet);
            if (ret < 0) {
                //printf("Error sending packet to decoder for stream %d.\n", streamIndex);
                return -1;
            }

            ret = avcodec_receive_frame(codecContext, frame);
            if (ret == AVERROR(EAGAIN) || ret == AVERROR_EOF) {
                //break;
            } else if (ret < 0) {
                return -1;
            }
            av_packet_unref(&packet);
        }
    }

    av_frame_free(&frame);

    return 0;
}

void log_callback(void *ptr, int level, const char *fmt, va_list vl) {
    if (level <= AV_LOG_ERROR) {
        longjmp(env, 1); 
    }
    return;
}

int BindCpu(int lcore)
{
    cpu_set_t mask;
    CPU_ZERO(&mask);
    CPU_SET(lcore, &mask);
    if (pthread_setaffinity_np(pthread_self(), sizeof(mask), &mask) < 0) {
        return -1;
    }
    return 0;
}

int check_file_integrity(char *inputFile)
{
    AVFormatContext *formatContext = NULL;

    if (setjmp(env) != 0) {
        return -1;
    }

    if (avformat_open_input(&formatContext, inputFile, NULL, NULL) < 0) {
        //printf("Could not open input file '%s'.\n", inputFile);
        return -1;
    }

    if (avformat_find_stream_info(formatContext, NULL) < 0) {
        //printf("Could not find stream information.\n");
        avformat_close_input(&formatContext);
        return -1;
    }
    int i;
    for (i = 0; i < formatContext->nb_streams; i++)
    {
        AVStream *stream = formatContext->streams[i];
        const AVCodec *codec = avcodec_find_decoder(stream->codecpar->codec_id);
        if (!codec) {
            //printf("Codec not found for stream %d.\n", i);
            continue;
        }

        AVCodecContext *codecContext = avcodec_alloc_context3(codec);
        if (!codecContext) {
            //printf("Could not allocate codec context for stream %d.\n", i);
            continue;
        }

        if (avcodec_parameters_to_context(codecContext, stream->codecpar) < 0) {
            //printf("Could not copy codec parameters to context for stream %d.\n", i);
            avcodec_free_context(&codecContext);
            continue;
        }

        if (avcodec_open2(codecContext, codec, NULL) < 0) {
            //printf("Could not open codec for stream %d.\n", i);
            avcodec_free_context(&codecContext);
            continue;
        }

        int ret = decode_stream(formatContext, i, codecContext);

        // 释放解码器上下文
        avcodec_free_context(&codecContext);
        if (ret < 0)
            return ret;
    }

    // 关闭输入文件
    avformat_close_input(&formatContext);
    return 0;
}

long get_file_size(const char *filename) {
    int fd = open(filename, O_RDONLY);  // 以只读模式打开文件
    if (fd == -1) {
        perror("Failed to open file");
        return -1;  // 错误处理
    }

    struct stat file_info;
    if (fstat(fd, &file_info) != 0) {
        perror("Failed to get file status");
        close(fd);
        return -1;  // 错误处理
    }

    close(fd);  // 关闭文件描述符

    return file_info.st_size;  // 返回文件大小
}

int main(int argc, char **argv) {
    const char *inputFileDir = argv[1]; // 输入文件路径
    BindCpu(2);
    av_log_set_level(AV_LOG_ERROR);
    av_log_set_callback(log_callback);

    DIR* dir = opendir(inputFileDir);  // 打开目录
    if (dir == NULL) {
        perror("opendir failed");
        return;
    }

    struct dirent* entry;
    while ((entry = readdir(dir)) != NULL) {  // 遍历目录中的每一项
        // 忽略 "." 和 ".." 目录
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) {
            continue;
        }

        // 构建完整的文件路径
        char full_path[1024];
        snprintf(full_path, sizeof(full_path), "%s/%s", inputFileDir, entry->d_name);

        struct timeval pre, now;
        gettimeofday(&pre, NULL);
        int ret = check_file_integrity(full_path);
        gettimeofday(&now, NULL);

        if (ret == 0) {
            printf("%s is ok, filesize is %ld KB, use time is %ums\n", full_path, get_file_size(full_path)/1000, (now.tv_sec - pre.tv_sec) * 1000 + (now.tv_usec - pre.tv_usec)/1000);
        } else {
            printf("%s is err, filesize is %u KB, use time is %ums\n", full_path, get_file_size(full_path)/1000, (now.tv_sec - pre.tv_sec) * 1000 + (now.tv_usec - pre.tv_usec)/1000);
        }
    }

    closedir(dir);  // 关闭目录

    return 0;
}