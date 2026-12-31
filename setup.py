# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

"""
Script for installation and distribution.

You can use environment variable `NNI_RELEASE` to set release version.

If release version is not set, default to a development build whose version string will be `999.dev0`.


## Prepare Environment ##

Install development dependencies:

  $ pip install -U -r dependencies/setup.txt
  $ pip install -r dependencies/develop.txt


## Development ##

Build and install for development:

  $ PYTHONPATH="$PWD" python -c 'import nni; print(nni.__version__)'

The source-only SDK workflow does not build the manager. Legacy explicit
`develop --skip-ts` is retained, but not a qualified editable install.

Uninstall:

  $ pip uninstall nni

Remove generated files: (use "--all" to remove built wheel)

  $ python setup.py clean [--all]

Compile TypeScript modules without re-install:

  $ python setup.py build_ts


## Release ##

For the supported Linux x86_64 locked release workflow, use a clean
disposable Git checkout, a prepared Python packaging environment, and:

  $ NNI_RELEASE=999.0.1 NNI_LOCKED_OUTPUT=/absolute/fresh/output python setup.py build_ts
  $ NNI_RELEASE=999.0.1 python -m pip wheel --no-deps .

999.0.1 is a test version, not release authorization. No manylinux or
unsupported-platform compatibility is claimed. See
modernization/environment/LOCKED-TOOLCHAIN.md for prerequisites and policy.

"""

import glob
import os
from pathlib import Path
import shutil
import sys

# Import setuptools first: the remaining compatibility-only clean command
# comes from its bundled distutils, not the removed CPython stdlib module.
import setuptools
from setuptools import Command
from setuptools.command.build import build
from setuptools.command.develop import develop
from distutils.command.clean import clean

# PEP 517 executes setup.py through its backend, without promising that
# the source root is on sys.path. Local build helpers are not dependencies.
sys.path.insert(0, str(Path(__file__).resolve().parent))

release = os.environ.get('NNI_RELEASE')

#def _get_jupyter_lab_version():
#    try:
#        import jupyterlab
#        return jupyterlab.__version__
#    except ImportError:
#        return '3.x'

#jupyter_lab_major_version = _get_jupyter_lab_version().split('.')[0]

#def check_jupyter_lab_version():
#    environ_version = os.environ.get('JUPYTER_LAB_VERSION')
#
#    jupyter_lab_version = _get_jupyter_lab_version()
#
#    if environ_version:
#        if jupyter_lab_version.split('.')[0] != environ_version.split('.')[0]:
#            sys.exit(f'ERROR: To build a jupyter lab extension, run "JUPYTER_LAB_VERSION={jupyter_lab_version}", current: {environ_version} ')
#    elif jupyter_lab_version.split('.')[0] != '3':
#        sys.exit(f'ERROR: To build a jupyter lab extension, run "JUPYTER_LAB_VERSION={jupyter_lab_version}" first for nondefault version(3.x)')

def _setup():
    wheel_commands = {}
    if 'bdist_wheel' in sys.argv:
        try:
            from setuptools.command.bdist_wheel import bdist_wheel
        except ImportError:
            from wheel.bdist_wheel import bdist_wheel
        from modernization.environment.locked_packaging import require_stage

        class LockedWheel(bdist_wheel):
            def finalize_options(self):
                if self.plat_name not in (None, 'linux_x86_64'):
                    raise RuntimeError('locked wheel requires linux_x86_64; no manylinux or other platform claim')
                self.plat_name = 'linux_x86_64'
                super().finalize_options()

            def run(self):
                if self.skip_build:
                    raise RuntimeError('locked wheel does not support skip-build')
                require_stage(release)
                if self.get_tag() != ('py3', 'none', 'linux_x86_64'):
                    raise RuntimeError('unexpected locked wheel tag')
                super().run()

        wheel_commands['bdist_wheel'] = LockedWheel
    setuptools.setup(
        name = 'nni',
        version = release or '999.dev0',
        description = 'Neural Network Intelligence project',
        long_description = open('README.md', encoding='utf-8').read(),
        long_description_content_type = 'text/markdown',
        url = 'https://github.com/Microsoft/nni',
        author = 'Microsoft NNI Team',
        author_email = 'nni@microsoft.com',
        license = 'MIT',
        classifiers = [
            'License :: OSI Approved :: MIT License',
            'Operating System :: POSIX :: Linux',
            'Programming Language :: Python :: 3 :: Only',
            'Programming Language :: Python :: 3.11',
            'Programming Language :: Python :: 3.12',
            'Programming Language :: Python :: 3.13',
            'Programming Language :: Python :: 3.14',
            'Programming Language :: Python :: 3.15',
            'Programming Language :: Python :: Implementation :: CPython',
            'Topic :: Scientific/Engineering :: Artificial Intelligence',
        ],

        packages = _find_python_packages(),
        package_data = {
            'nni': _find_requirements_txt() + _find_default_config(),  # setuptools issue #1806
            'nni_assets': _find_asset_files(),
            'nni_node': _find_node_files()  # note: this does not work before building
        },

        data_files = _get_data_files(),

        python_requires = '>=3.11,<3.16',
        install_requires = _read_requirements_txt('dependencies/required.txt'),
        extras_require = {
            'Anneal': _read_requirements_txt('dependencies/required_extra.txt', 'Anneal'),
            'SMAC': _read_requirements_txt('dependencies/required_extra.txt', 'SMAC'),
            'BOHB': _read_requirements_txt('dependencies/required_extra.txt', 'BOHB'),
            'PPOTuner': _read_requirements_txt('dependencies/required_extra.txt', 'PPOTuner'),
            'DNGO': _read_requirements_txt('dependencies/required_extra.txt', 'DNGO'),
            'all': _read_requirements_txt('dependencies/required_extra.txt'),
        },

        entry_points = {
            'console_scripts' : [
                'nnictl = nni.tools.nnictl.nnictl:parse_args'
            ]
        },

        cmdclass = {
            'build': Build,
            'build_ts': BuildTs,
            'clean': Clean,
            'develop': Develop,
            **wheel_commands,
        }
    )

def _get_data_files():
    data_files = []
#    if jupyter_lab_major_version == '2':
#        extension_file = glob.glob("nni_node/jupyter-extension/extensions/nni-jupyter-extension*.tgz")
#        data_files = [('share/jupyter/lab/extensions', extension_file)]
    return data_files

def _find_python_packages():
    packages = []
    for dirpath, dirnames, filenames in os.walk('nni'):
        if '/__pycache__' not in dirpath and '/.mypy_cache' not in dirpath and '/default_config' not in dirpath:
            packages.append(dirpath.replace('/', '.'))
    return sorted(packages) + ['nni_assets'] + (['nni_node'] if os.path.isdir('nni_node') else [])

def _find_requirements_txt():
    requirement_files = []
    for dirpath, dirnames, filenames in os.walk('nni'):
        if 'requirements.txt' in filenames:
            requirement_files.append(os.path.join(dirpath[len('nni/'):], 'requirements.txt'))
    return requirement_files

def _find_default_config():
    return ['runtime/default_config/' + name for name in os.listdir('nni/runtime/default_config')]

def _find_asset_files():
    files = []
    for dirpath, dirnames, filenames in os.walk('nni_assets'):
        for filename in filenames:
            if os.path.splitext(filename)[1] == '.py':
                files.append(os.path.join(dirpath[len('nni_assets/'):], filename))
    return sorted(files)

def _find_node_files():
    if not os.path.exists('nni_node'):
        # Metadata hooks are allowed before staging. Build/LockedWheel
        # require a verified stage; this is not permission for an empty wheel.
        return []
    files = []
    for dirpath, dirnames, filenames in os.walk('nni_node'):
        for filename in filenames:
            files.append(os.path.join(dirpath[len('nni_node/'):], filename))
    if '__init__.py' in files:
        files.remove('__init__.py')
    return sorted(files)

def _read_requirements_txt(file_path, section=None):
    with open(file_path) as f:
        lines = [line.strip() for line in f.readlines() if line.strip()]  # remove whitespaces and empty lines
    if section is None:
        return [line for line in lines if not line.startswith('#')]
    selected_lines = []
    started = False
    for line in lines:
        if started:
            if line.startswith('#'):
                return selected_lines
            else:
                selected_lines.append(line)
        elif line.startswith('# ' + section):
            started = True
    return selected_lines

def _using_conda_or_virtual_environment():
    return sys.prefix != sys.base_prefix or os.path.isdir(os.path.join(sys.prefix, 'conda-meta'))

class BuildTs(Command):
    description = 'build TypeScript modules'

    user_options = []

    def initialize_options(self):
        pass

    def finalize_options(self):
        pass

    def run(self):
        #check_jupyter_lab_version()
        import setup_ts
        setup_ts.build(release)

class Build(build):
    def run(self):
        if not release:
            sys.exit('Please set environment variable "NNI_RELEASE=<release_version>"')

        #check_jupyter_lab_version()

        if os.path.islink('nni_node/main.js'):
            sys.exit('A development build already exists. Please uninstall NNI and run "python3 setup.py clean".')
        from modernization.environment.locked_packaging import require_stage
        require_stage(release)
        open('nni/version.py', 'w').write(f"__version__ = '{release}'")
        super().run()

class Develop(develop):
    user_options = develop.user_options + [
        ('no-user', None, 'Prevent automatically adding "--user"'),
        ('skip-ts', None, 'Prevent building TypeScript modules')
    ]

    boolean_options = develop.boolean_options + ['no-user', 'skip-ts']

    def initialize_options(self):
        super().initialize_options()
        self.no_user = None
        self.skip_ts = None

    def finalize_options(self):
        # if `--user` or `--no-user` is explicitly set, do nothing
        # otherwise activate `--user` if using system python
        if not self.user and not self.no_user:
            self.user = not _using_conda_or_virtual_environment()
        super().finalize_options()

    def run(self):
        open('nni/version.py', 'w').write("__version__ = '999.dev0'")
        if not self.skip_ts:
            import setup_ts
            setup_ts.build(release=None)
        super().run()

class Clean(clean):
    def finalize_options(self):
        self._all = self.all
        self.all = True  # always use `clean --all`
        super().finalize_options()

    def run(self):
        super().run()
        import setup_ts
        setup_ts.clean()
        _clean_temp_files()
        shutil.rmtree('nni.egg-info', ignore_errors=True)
        if self._all:
            shutil.rmtree('dist', ignore_errors=True)


def _clean_temp_files():
    for pattern in _temp_files:
        for path in glob.glob(pattern):
            if os.path.islink(path) or os.path.isfile(path):
                os.remove(path)
            else:
                shutil.rmtree(path)

_temp_files = [
    # unit test
    'test/model_path/',
    'test/temp.json',
    'test/ut/sdk/*.pth',

    # example
    'nni_assets/**/data/',
]


if __name__ == '__main__':
    _setup()
