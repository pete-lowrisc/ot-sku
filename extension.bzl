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
        "url": "https://github.com/pete-lowrisc/ot-sku/releases/download/relflow_presign_TAG/presign_perso.tar.xz",
        "digest": "sha256:506ea981ccd07dcff464b846913c2be8395a534e1cf61ea669ccbbab9b95bc2a",
    },
    "presign_rom_ext": {
        "url": "https://github.com/pete-lowrisc/ot-sku/releases/download/relflow_presign_TAG/presign_rom_ext.tar.xz",
        "digest": "sha256:e23193ca53cd69ec62c0e4a3834e7603a36544f54639d36af625f0def45483d7",
    },
    "perso_release": {
        "url": "https://github.com/pete-lowrisc/ot-sku/releases/download/relflow_postsign_TAG/perso_release.tar.xz",
        "digest": "sha256:0de9ec2af3e18614c051d8723174731a96f678cd2bb5e166c70e6f3b6ae35c0f",
    },
    "rom_ext_release": {
        "url": "https://github.com/pete-lowrisc/ot-sku/releases/download/relflow_postsign_TAG/rom_ext_release.tar.xz",
        "digest": "sha256:8568f47b8904c64bdd88f3dbb7a272a108e5096932b61502347b2fd8fb3f185c",
    },
}

def _extra_impl(_mctx):
    for (name, info) in _ARCHIVES.items():
        # Copy the dict (excluding digest) otherise we'll modify _ARCHIVES
        info_args = {k: v for k, v in info.items() if k != "digest"}

        if "digest" in info:
            # We have a digest, check it's formatting
            first_part, sep, second_part = info["digest"].partition(":")

            if sep and first_part != "sha256":
                # Hash prefix is specified but not valid
                fail("Bad hash type in ARCHIVES list: '{}' is not supported".format(first_part))
            else:
                # Grab the digest value
                # Also support sha256 digests with value and no hash-type prefix
                info_args["sha256"] = second_part if sep else first_part

        http_archive(
            name = name,
            **info_args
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
