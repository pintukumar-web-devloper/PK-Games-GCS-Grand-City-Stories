extends Node
## Downloads the small INT8 Hindi/Hinglish ASR asset set from Hugging Face.
## Model files stay outside GitHub; they are stored in the app's user:// directory.
## This downloader does not perform ASR. sherpa-onnx runtime integration is separate.

signal download_started(file_name: String)
signal download_progress(file_name: String, downloaded_bytes: int, total_bytes: int)
signal download_finished(file_name: String, local_path: String)
signal all_downloads_finished(model_directory: String)
signal download_failed(file_name: String, reason: String)

const MODEL_DIRECTORY := "user://models/gcs_hinglish_swift/"
const MODEL_BASE_URL := "https://huggingface.co/parismitaglobalsolutions/indicconformer-sherpa-onnx/resolve/main/hi-hinglish-swift/"

const MODEL_FILES := [
    {"name": "encoder.int8.onnx", "expected_bytes": 29100000},
    {"name": "decoder.int8.onnx", "expected_bytes": 131000000},
    {"name": "tokens.txt", "expected_bytes": 817000},
    {
        "name": "qwen2.5-0.5b-instruct-q4_k_m.gguf",
        "expected_bytes": 491000000,
        "url": "https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf?download=true"
    }
]

var _queue: Array[Dictionary] = []
var _active_request: HTTPRequest
var _active_file: Dictionary = {}
var _busy := false
var _last_progress_bytes := -1

func _process(_delta: float) -> void:
    if not _busy or not is_instance_valid(_active_request):
        return
    var downloaded := _active_request.get_downloaded_bytes()
    if downloaded != _last_progress_bytes:
        _last_progress_bytes = downloaded
        download_progress.emit(str(_active_file.get("name", "unknown")), downloaded, _active_request.get_body_size())

func is_model_downloaded() -> bool:
    for item in MODEL_FILES:
        var path := MODEL_DIRECTORY + str(item["name"])
        if not FileAccess.file_exists(path):
            return false
        var file := FileAccess.open(path, FileAccess.READ)
        if file == null:
            return false
        var minimum_bytes := int(item.get("expected_bytes", 1) * 0.90)
        if file.get_length() < minimum_bytes:
            return false
    return true

func start_model_download() -> bool:
    if _busy:
        return false
    var absolute_directory := ProjectSettings.globalize_path(MODEL_DIRECTORY)
    var mkdir_error := DirAccess.make_dir_recursive_absolute(absolute_directory)
    if mkdir_error != OK:
        download_failed.emit("model folder", "फोन में मॉडल फोल्डर नहीं बन सका।")
        return false

    _queue.clear()
    for item in MODEL_FILES:
        var local_path := MODEL_DIRECTORY + str(item["name"])
        var complete := false
        if FileAccess.file_exists(local_path):
            var existing := FileAccess.open(local_path, FileAccess.READ)
            var minimum_bytes := int(item.get("expected_bytes", 1) * 0.90)
            complete = existing != null and existing.get_length() >= minimum_bytes
        if not complete:
            if FileAccess.file_exists(local_path):
                DirAccess.remove_absolute(ProjectSettings.globalize_path(local_path))
            _queue.append(item)

    if _queue.is_empty():
        all_downloads_finished.emit(MODEL_DIRECTORY)
        return true

    _busy = true
    _download_next()
    return true

func _download_next() -> void:
    if _queue.is_empty():
        _busy = false
        all_downloads_finished.emit(MODEL_DIRECTORY)
        return

    _active_file = _queue.pop_front()
    _last_progress_bytes = -1
    var file_name := str(_active_file["name"])
    _active_request = HTTPRequest.new()
    _active_request.timeout = 0.0
    _active_request.download_file = MODEL_DIRECTORY + file_name
    _active_request.body_size_limit = -1
    add_child(_active_request)
    _active_request.request_completed.connect(_on_request_completed)
    download_started.emit(file_name)

    var url := str(_active_file.get("url", MODEL_BASE_URL + file_name + "?download=true"))
    var error := _active_request.request(url)
    if error != OK:
        _fail_active("डाउनलोड अनुरोध शुरू नहीं हो सका: " + str(error))

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
    var file_name := str(_active_file.get("name", "unknown"))
    var local_path := MODEL_DIRECTORY + file_name

    if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
        _fail_active("Hugging Face से डाउनलोड पूरा नहीं हुआ (HTTP " + str(response_code) + ").")
        return

    if not FileAccess.file_exists(local_path):
        _fail_active("डाउनलोड की गई फाइल फोन में नहीं मिली।")
        return

    var file := FileAccess.open(local_path, FileAccess.READ)
    var minimum_bytes := int(_active_file.get("expected_bytes", 1) * 0.90)
    if file == null or file.get_length() < minimum_bytes:
        _fail_active("डाउनलोड की गई मॉडल फाइल अधूरी या पढ़ने योग्य नहीं है।")
        return

    download_finished.emit(file_name, local_path)
    _cleanup_request()
    _download_next()

func _fail_active(reason: String) -> void:
    var file_name := str(_active_file.get("name", "unknown"))
    var local_path := MODEL_DIRECTORY + file_name
    if FileAccess.file_exists(local_path):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(local_path))
    download_failed.emit(file_name, reason)
    _cleanup_request()
    _busy = false
    _queue.clear()

func _cleanup_request() -> void:
    if is_instance_valid(_active_request):
        _active_request.queue_free()
    _active_request = null
    _active_file.clear()
    _last_progress_bytes = -1

func cancel_download() -> void:
    if is_instance_valid(_active_request):
        _active_request.cancel_request()
    _fail_active("डाउनलोड रद्द किया गया।")
