load("@minimal_racket//:racket.bzl",
     "racket_binary", "racket_library", "racket_phase_shift", "racket_test")

racket_library(
    name = "lib1",
    srcs  = ["lib1.rkt"],
)

racket_library(
    name = "binary-base",
    srcs  = ["binary-base.rkt"],
    deps = [
        ":lib1",
        "//examples/foo-collection",
    ]
)

racket_binary(
    name = "binary-example",
    main_module = "binary-base.rkt",
    deps = [
        ":binary-base"
    ]
)

racket_test(
    name = "test-example",
    main_module = "binary-base.rkt",
    deps = [
        ":binary-base"
    ]
)

racket_library(
    name = "hello-world-server",
    srcs = ["hello-world-server.rkt"],
)

racket_binary(
    name = "hello-world-server-bin",
    main_module = "hello-world-server.rkt",
    deps = [
        ":hello-world-server",
    ]
)

racket_library(
    name = "data-example",
    srcs  = ["data-example.rkt"],
    data = ["test-data1"],
)

racket_test(
    name = "data-example_test",
    main_module = "data-example.rkt",
    deps = [
        ":data-example"
    ],
    data = ["test-data2"],
)

racket_library(
    name = "runtime-data-lib",
    srcs = ["runtime-data-lib.rkt"],
    data = ["test-data1"],
)

racket_library(
    name = "for-syntax-macro-lib",
    srcs = ["for-syntax-macro-lib.rkt"],
    for_syntax_deps = [":runtime-data-lib"],
)

racket_library(
    name = "for-syntax-example",
    srcs = ["for-syntax-example.rkt"],
    deps = [":for-syntax-macro-lib"],
)

racket_test(
    name = "for-syntax-example_test",
    main_module = "for-syntax-example.rkt",
    deps = [":for-syntax-example"],
)

racket_library(
    name = "template-helper",
    srcs = ["template-helper.rkt"],
    for_template_deps = [":runtime-data-lib"],
)

racket_library(
    name = "template-macro-lib",
    srcs = ["template-macro-lib.rkt"],
    for_syntax_deps = [":template-helper"],
)

racket_library(
    name = "template-example",
    srcs = ["template-example.rkt"],
    deps = [":template-macro-lib"],
)

racket_test(
    name = "template-example_test",
    main_module = "template-example.rkt",
    deps = [":template-example"],
)

racket_library(
    name = "for-syntax-data-lib",
    srcs = ["for-syntax-data-lib.rkt"],
    for_syntax_data = ["test-data1"],
)

racket_library(
    name = "for-syntax-data-example",
    srcs = ["for-syntax-data-example.rkt"],
    deps = [":for-syntax-data-lib"],
)

racket_test(
    name = "for-syntax-data-example_test",
    main_module = "for-syntax-data-example.rkt",
    deps = [":for-syntax-data-example"],
)

racket_phase_shift(
    name = "runtime-data-lib-for-meta2",
    shift = 2,
    deps = [":runtime-data-lib"],
)

racket_library(
    name = "meta2-example",
    srcs = ["meta2-example.rkt"],
    deps = [":runtime-data-lib-for-meta2"],
)

racket_test(
    name = "meta2-example_test",
    main_module = "meta2-example.rkt",
    deps = [":meta2-example"],
)

racket_library(
    name = "for-label-example",
    srcs = ["for-label-example.rkt"],
    for_label_deps = [":runtime-data-lib"],
)

racket_test(
    name = "for-label-example_test",
    main_module = "for-label-example.rkt",
    deps = [":for-label-example"],
)

racket_library(
    name = "collection-for-syntax-example",
    srcs = ["collection-for-syntax-example.rkt"],
    for_syntax_deps = ["//examples/foo-collection:foo-data-collection"],
)

racket_test(
    name = "collection-for-syntax-example_test",
    main_module = "collection-for-syntax-example.rkt",
    deps = [":collection-for-syntax-example"],
)

genrule(
    name = "gen-test-data",
    outs = ["generated-data.txt"],
    cmd = "echo 'generated data' > $@",
)

racket_library(
    name = "generated-data-lib",
    srcs = ["generated-data-lib.rkt"],
    data = [":gen-test-data"],
)

racket_library(
    name = "generated-for-syntax-example",
    srcs = ["generated-for-syntax-example.rkt"],
    for_syntax_deps = [":generated-data-lib"],
)

racket_test(
    name = "generated-for-syntax-example_test",
    main_module = "generated-for-syntax-example.rkt",
    deps = [":generated-for-syntax-example"],
)

racket_library(
    name = "reproducible-zo-test",
    srcs = ["reproducible-zo-test.rkt"],
    data = [
        ":for-syntax-data-example",
        ":for-syntax-data-lib",
    ],
    deps = [
        "//build_rules:bazel-tools",
    ],
)

racket_test(
    name = "reproducible-zo-test_test",
    main_module = "reproducible-zo-test.rkt",
    deps = [
        ":reproducible-zo-test",
    ],
)
