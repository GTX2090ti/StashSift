#!/usr/bin/env python3
"""L10n 生成物护栏（验证 / 打包前必跑）。

等价于：python tools/gen-l10n-used-keys.py --check
生成结果写到临时文件后与已提交的 entry/src/test/L10nUsedKeys.ets 比对，
不一致（新增 / 修改文案后忘了重新生成）时打印 unified diff 并以非 0 退出；
不会就地重写生成物，所以能真正拦住「忘跑生成器」。
"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def main():
    gen = os.path.join(HERE, 'gen-l10n-used-keys.py')
    return subprocess.call([sys.executable, gen, '--check'])


if __name__ == '__main__':
    sys.exit(main())
