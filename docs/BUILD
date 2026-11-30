load("@bazel_latex//:latex.bzl", "latex_document")
load("@bazel_lib//lib:copy_file.bzl", "copy_file")
load("@bazel_lib//lib:directory_path.bzl", "make_directory_path")
load("@rules_hdl_docs_pip_deps//:requirements.bzl", "all_requirements")
load("@rules_pkg//pkg:mappings.bzl", "REMOVE_BASE_DIRECTORY", "pkg_attributes", "pkg_files")
load("@rules_pkg//pkg:tar.bzl", "pkg_tar")
load("@rules_python//python:pip.bzl", "compile_pip_requirements")
load("@sphinxdocs//sphinxdocs:sphinx.bzl", "sphinx_build_binary", "sphinx_docs")

package(default_visibility = ["//visibility:public"])

SPHINX_TEXLIVE_DEPS = [
    "@bazel_latex//packages:amsmath",
    "@bazel_latex//packages:babel_english",
    "@bazel_latex//packages:silence",
    "@bazel_latex//packages:xcharter",
    "@bazel_latex//packages:fontspec",
    "@bazel_latex//packages:xcolor",
    "@bazel_latex//packages:float",
    "@bazel_latex//packages:capt-of",
    "@bazel_latex//packages:multicol",
    "@bazel_latex//packages:framed",
    "@bazel_latex//packages:upquote",
    "@bazel_latex//packages:needspace",
    "@bazel_latex//packages:tabulary",
    "@bazel_latex//packages:booktabs",
    "@bazel_latex//packages:parskip",
    "@bazel_latex//packages:fancyhdr",
    "@bazel_latex//packages:titlesec",
    "@bazel_latex//packages:geometry",
    "@bazel_latex//packages:hyperref",
    "@bazel_latex//packages:amssymb",
    "@bazel_latex_texlive//:texlive_texmf__texmf-dist__tex__latex__cmap",
    "@bazel_latex_texlive//:texlive_texmf__texmf-dist__tex__latex__fncychap",
    "@bazel_latex_texlive//:texlive_texmf__texmf-dist__tex__latex__wrapfig",
    "@bazel_latex_texlive//:texlive_texmf__texmf-dist__tex__latex__lato",
    "@bazel_latex_texlive//:texlive_texmf__texmf-dist__tex__latex__inconsolata",
    "@bazel_latex_texlive//:texlive_texmf__texmf-dist__tex__latex__fontaxes",
    "@bazel_latex_texlive//:texlive_texmf__texmf-dist__tex__latex__fancyvrb",
    "@bazel_latex_texlive//:texlive_texmf__texmf-dist__tex__latex__varwidth",
    "@bazel_latex_texlive//:texlive_texmf__texmf-dist__tex__latex__ellipse",
    "@bazel_latex_texlive//:texlive_texmf__texmf-dist__tex__latex__pict2e",
    "@bazel_latex_texlive//:texlive_texmf__texmf-dist__fonts__truetype__typoland__lato",
]

compile_pip_requirements(
    name = "python_requirements",
    src = "requirements.txt",
    extra_args = ["--strip-extras"],
    requirements_txt = "requirements.out",
)

sphinx_build_binary(
    name = "_sphinx-build",
    deps = all_requirements,
)

sphinx_docs(
    name = "rules_hdl_docs",
    srcs = glob(["source/**/*"]),
    allow_persistent_workers = False,
    config = "source/conf.py",
    extra_opts = ["-W"],
    formats = [
        "html",
        "latex",
    ],
    sphinx = ":_sphinx-build",
    strip_prefix = "docs/source",
)

filegroup(
    name = "rules_hdl_docs_html",
    srcs = [":rules_hdl_docs"],
    output_group = "html",
)

filegroup(
    name = "rules_hdl_docs_latex",
    srcs = [":rules_hdl_docs"],
    output_group = "latex",
)

copy_file(
    name = "_main_tex",
    src = make_directory_path("main_doc", ":rules_hdl_docs_latex", "rules_hdl--docs.tex"),
    out = "main.tex",
)

latex_document(
    name = "rules_hdl_docs_pdf",
    srcs = [":rules_hdl_docs_latex"] + SPHINX_TEXLIVE_DEPS,
    main = ":_main_tex",
)

pkg_files(
    name = "_tarball_layout",
    srcs = [
        ":rules_hdl_docs_html",
        ":rules_hdl_docs_pdf",
    ],
    attributes = pkg_attributes(mode = "0755"),
    renames = {
        ":rules_hdl_docs_html": REMOVE_BASE_DIRECTORY,
        ":rules_hdl_docs_pdf": "rules_hdl--docs.pdf",
    },
)

pkg_tar(
    name = "rules_hdl_docs_tarball",
    srcs = [":_tarball_layout"],
)
