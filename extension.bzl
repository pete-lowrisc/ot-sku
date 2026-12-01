# Copyright lowRISC contributors (OpenTitan project).
# Licensed under the Apache License, Version 2.0, see LICENSE for details.
# SPDX-License-Identifier: Apache-2.0

load("@bazel_tools//tools/build_defs/repo:http.bzl", "http_archive")

def _hub_repo_impl(rctx):
    for folder_name, spoke_file in rctx.attr.repo_mapping.items():
        # Get the absolute path to the spoke repository's root
        # using the label of a file in the root of the spoke repository.
        spoke_path = rctx.path(spoke_file).dirname

        # Symlink the entire spoke repo to a top-level folder in the hub
        rctx.symlink(spoke_path, folder_name)

    # Create a root BUILD file so Bazel recognizes these as packages
    rctx.file("BUILD.bazel", "# Hub Root")

hub_repo = repository_rule(
    implementation = _hub_repo_impl,
    attrs = {"repo_mapping": attr.string_keyed_label_dict(
        doc = "Map hub symlink names to spoke repositories.  The spoke repo should be the label of a file in the root of the spoke repo (e.g. BUILD.bazel)",
    )},
)

# Important note: this dictionary is read and modified by the release script (script/release.py).
# Therefore, it needs to remain a constant dictionary which can be parsed by the python ast module.
_ARCHIVES = {
    "presign_perso": {
        "url": "https://github.com/pete-lowrisc/ot-sku/releases/download/test_01122026_newscript/presign_perso.tar.xz",
        "sha256": "506ea981ccd07dcff464b846913c2be8395a534e1cf61ea669ccbbab9b95bc2a",
    },
    "presign_rom_ext": {
        "url": "https://github.com/pete-lowrisc/ot-sku/releases/download/test_01122026_newscript/presign_rom_ext.tar.xz",
        "sha256": "3fba82b64063df1ffe489cf9bf6f09490f6e88351d947e460da542d2ab62e63a",
    },
    "perso_release": {
        "url": "https://github.com/pete-lowrisc/ot-sku/releases/download/test_01122026_newscript_postsign2/perso_release.tar.xz",
        "sha256": "d380d11657356e0669bbc974cc6a4c59e847cd4b56dcf0834628a0734d588a91",
    },
    "rom_ext_release": {
        "url": "https://github.com/pete-lowrisc/ot-sku/releases/download/test_01122026_newscript_postsign2/rom_ext_release.tar.xz",
        "sha256": "68e7b09ed7b1bf6545498489d70135a9cf4ad93dba981457dc8274cbe8e344a6",
    },
}

def _extra_impl(mctx):
    for (name, info) in _ARCHIVES.items():
        http_archive(
            name = name,
            **info
        )
    hub_repo(
        name = "provisioning_exts_extra",
        repo_mapping = {
            name: "@{}//:BUILD.bazel".format(name)
            for name in _ARCHIVES
        },
    )

extra = module_extension(
    implementation = _extra_impl,
)
