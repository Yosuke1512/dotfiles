import os

def Settings(**kwargs):
    filename = kwargs['filename']
    project_root = filename

    # プロジェクトルートを探す
    markers = ['include', 'CMakeLists.txt', 'Makefile', '.git']
    
    while project_root != '/':
        project_root = os.path.dirname(project_root)
        if any(os.path.exists(os.path.join(project_root, marker)) for marker in markers):
            break
    
    # ファイルの拡張子から言語を判定
    if filename.endswith(('.c', '.h')):
        language = 'c'
    else:  # .cpp, .cc, .cxx, .hpp など
        language = 'c++'
    
    flags = ['-x', language, '-std=c++17' if language == 'c++' else '-std=c11']
    
    # include/ディレクトリがあれば追加
    include_dir = os.path.join(project_root, 'include')
    if os.path.exists(include_dir):
        flags.extend(['-I', include_dir])
    
    return {'flags': flags}
