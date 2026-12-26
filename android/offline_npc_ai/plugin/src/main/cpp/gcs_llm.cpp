#include <jni.h>
#include <android/log.h>
#include <algorithm>
#include <mutex>
#include <string>
#include <vector>
#include "llama.h"

#define LOG_TAG "GCSOfflineLLM"
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)

static std::mutex g_mutex;
static llama_model *g_model = nullptr;
static llama_context *g_context = nullptr;
static bool g_backend_ready = false;

static void release_locked() {
    if (g_context) {
        llama_free(g_context);
        g_context = nullptr;
    }
    if (g_model) {
        llama_model_free(g_model);
        g_model = nullptr;
    }
    if (g_backend_ready) {
        llama_backend_free();
        g_backend_ready = false;
    }
}

extern "C"
JNIEXPORT jint JNICALL
Java_com_pkgames_gcsofflineai_GCSOfflineAIPlugin_nativeLoadLlm(
        JNIEnv *env, jobject, jstring jmodel_path) {
    std::lock_guard<std::mutex> guard(g_mutex);
    release_locked();

    const char *model_path = env->GetStringUTFChars(jmodel_path, nullptr);
    if (!model_path) return 1;

    llama_backend_init();
    g_backend_ready = true;

    llama_model_params model_params = llama_model_default_params();
    model_params.n_gpu_layers = 0;
    g_model = llama_model_load_from_file(model_path, model_params);
    env->ReleaseStringUTFChars(jmodel_path, model_path);
    if (!g_model) {
        LOGE("Could not load local GGUF model");
        release_locked();
        return 2;
    }

    llama_context_params context_params = llama_context_default_params();
    context_params.n_ctx = 1024;
    context_params.n_batch = 512;
    context_params.n_ubatch = 256;
    context_params.n_threads = 2;
    context_params.n_threads_batch = 2;
    context_params.offload_kqv = false;
    g_context = llama_init_from_model(g_model, context_params);
    if (!g_context) {
        LOGE("Could not create local inference context");
        release_locked();
        return 3;
    }
    return 0;
}

extern "C"
JNIEXPORT jstring JNICALL
Java_com_pkgames_gcsofflineai_GCSOfflineAIPlugin_nativeGenerateLlm(
        JNIEnv *env, jobject, jstring jprompt, jint max_tokens) {
    std::lock_guard<std::mutex> guard(g_mutex);
    if (!g_model || !g_context) return env->NewStringUTF("");

    const char *raw_prompt = env->GetStringUTFChars(jprompt, nullptr);
    if (!raw_prompt) return env->NewStringUTF("");
    std::string prompt =
        "<|im_start|>system\n"
        "You are a fictional NPC in a mobile open-world game. Reply naturally in Hindi. "
        "Keep the reply short, friendly and in character. Never claim to be a real person. "
        "Do not give real-world harmful instructions.\n<|im_end|>\n"
        "<|im_start|>user\n" + std::string(raw_prompt) +
        "\n<|im_end|>\n<|im_start|>assistant\n";
    env->ReleaseStringUTFChars(jprompt, raw_prompt);

    llama_memory_clear(llama_get_memory(g_context), false);
    const llama_vocab *vocab = llama_model_get_vocab(g_model);
    std::vector<llama_token> tokens(std::max<size_t>(512, prompt.size() + 16));
    int32_t token_count = llama_tokenize(
        vocab, prompt.c_str(), static_cast<int32_t>(prompt.size()),
        tokens.data(), static_cast<int32_t>(tokens.size()), true, true);
    if (token_count < 0) {
        tokens.resize(static_cast<size_t>(-token_count));
        token_count = llama_tokenize(
            vocab, prompt.c_str(), static_cast<int32_t>(prompt.size()),
            tokens.data(), static_cast<int32_t>(tokens.size()), true, true);
    }
    if (token_count <= 0 || token_count > 512) {
        LOGE("Prompt token count outside the mobile context budget: %d", token_count);
        return env->NewStringUTF("");
    }

    llama_batch batch = llama_batch_get_one(tokens.data(), token_count);
    if (llama_decode(g_context, batch) != 0) {
        LOGE("Prompt decode failed");
        return env->NewStringUTF("");
    }

    llama_sampler *sampler = llama_sampler_chain_init(llama_sampler_chain_default_params());
    llama_sampler_chain_add(sampler, llama_sampler_init_top_k(30));
    llama_sampler_chain_add(sampler, llama_sampler_init_top_p(0.85f, 1));
    llama_sampler_chain_add(sampler, llama_sampler_init_temp(0.75f));
    llama_sampler_chain_add(sampler, llama_sampler_init_dist(LLAMA_DEFAULT_SEED));

    std::string output;
    const int limit = std::clamp(static_cast<int>(max_tokens), 8, 80);
    char piece[512];
    for (int i = 0; i < limit; ++i) {
        const llama_token token = llama_sampler_sample(sampler, g_context, -1);
        llama_sampler_accept(sampler, token);
        if (llama_vocab_is_eog(vocab, token)) break;

        int32_t piece_len = llama_token_to_piece(vocab, token, piece, sizeof(piece), 0, true);
        if (piece_len < 0) continue;
        output.append(piece, static_cast<size_t>(piece_len));

        llama_batch next = llama_batch_get_one(const_cast<llama_token *>(&token), 1);
        if (llama_decode(g_context, next) != 0) break;
    }
    llama_sampler_free(sampler);

    // Keep generated dialogue bounded and discard accidental template markers.
    const size_t marker = output.find("<|im_");
    if (marker != std::string::npos) output.resize(marker);
    if (output.size() > 1200) output.resize(1200);
    return env->NewStringUTF(output.c_str());
}

extern "C"
JNIEXPORT void JNICALL
Java_com_pkgames_gcsofflineai_GCSOfflineAIPlugin_nativeFreeLlm(
        JNIEnv *, jobject) {
    std::lock_guard<std::mutex> guard(g_mutex);
    release_locked();
}
