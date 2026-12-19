#!/usr/bin/env bash
# F04-17f C.2b.2b.4c.3d.4: Azure empty-file applicability feasibility; not acceptance.
set -euo pipefail
umask 077
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
repo="$HOME/code/nni"
script="$root/scripts/f04-17f-step-c2b2b4c3d4-azure-empty-file.sh"
test -d "$root" && test ! -L "$root"
test -f "$script" && test ! -L "$script"
test "$(realpath -- "$0")" = "$script"
run=$(mktemp -d "$root/step-c2b2b4c3d4-azure-empty-file-XXXXXX")
printf 'Evidence directory: %s\n' "$run"
cp -- "$script" "$run/driver.sh"
set +e
python3 -I -B - "$repo" "$root" "$run" <<'PY' 2>&1 | tee "$run/task.log"
import collections, hashlib, json, os, re, shutil, stat, subprocess, sys, zipfile
from pathlib import Path, PurePosixPath
repo, root, run = map(Path, sys.argv[1:])
base='0366684888961b4071fdf80ebf79a4cd91a7502b'
topic='04939ccbf29e9b4b836bdbbc6c086e7f8f733705'
manager='ts/nni_manager/'
docs={'ROADMAP.md','modernization/WP04-manager-webui.md','modernization/build/B03.md'}
targets={'azure-storage','kubernetes-client','swagger-fluent','request','form-data','@types/request'}
pins=[('step-a1-baseline-e9feK5','dd491d799abb38386e185aae2d0faeeb6b86abecd732a5d65a8a01addb91f92a','1d1c8cc67c873f85b820038d7b146cd30dc4c17372d8fd11f5b45e5f665c5941',21),('step-a1-baseline-r2-QR9rD9','3f4be3b3ae500fedf5c2b6483f05aa49029c0c1b222fe83e8fcd63da17917c6b','b08e46b1cd966f91270971ee910349307ababa071ae266523b8c8508096df935',35)]
# Exact original paths and retained-copy identities from verified A.2 R1 archive.
# Independently anchored to the 96 historical digests in the accepted A.1 R2 driver.
historical_pins=[{'entries': 913, 'path': 'step-c3b1-6hLZcb/runtime-evidence.sha256', 'sha256': '35bfd31175fe7628ee184b765a9ef7127f2322a649ae68c727e37da0328c6270'}, {'entries': 455, 'path': 'step-c3b2-XzXjWs/runtime-evidence.sha256', 'sha256': '56f34e7da03b00ef87fa43e4cd1fb623c07fd4ddf5bdcd7722d73c4c7bcbbcb6'}, {'entries': 355, 'path': 'step-c3c2-eYJrpR/runtime-evidence.sha256', 'sha256': '58766b5f29aa99db8f7228507f3f6245fb2ddc79aff02323c6adf2ebda9383fe'}, {'entries': 1155, 'path': 'step-c3c3-GqGDV3/runtime-evidence.sha256', 'sha256': '96e7b8d8b7b884bed5f925bd351b51cbb535c074adc3996c7a205302ee6b8317'}, {'entries': 751, 'path': 'step-c3d2-C3aFsu/runtime-evidence.sha256', 'sha256': '06c0614896457f04a8345558001d5121d67d46ef2aebebc1d38fb71ee5704622'}, {'entries': 24, 'path': 'step-c3d3-EiUn4T/runtime-evidence.sha256', 'sha256': 'c0b1aace6e6b0f794ecd49795b20918a80d3a91c051014c881b4d9ab8921113c'}, {'entries': 61, 'path': 'step-d0-9dJXC6/runtime-evidence.sha256', 'sha256': 'ccbfd451823cee52faf56cdd3c1b2ed42b3f5513411031dd837cd45d42360a05'}, {'entries': 37, 'path': 'step-d1a-27uHXA/runtime-evidence.sha256', 'sha256': '5ad947a9d84186dd9497136e4fc9a121dac19ba368bd83306ba915024b76c549'}, {'entries': 37, 'path': 'step-d1b-dFnmnK/runtime-evidence.sha256', 'sha256': '5ce84255b8ac5c7a79a05912629e2f5caec730cd7ea0dd9d7805aa55237322e3'}, {'entries': 131, 'path': 'step-d1c-hax9kG/runtime-evidence.sha256', 'sha256': 'e0f5a21856d5bf4d843e30b293e6626683935a552b6e3d9271d96fe7aab9522c'}, {'entries': 16, 'path': 'step-d1c-publish-Y9ZAhi/runtime-evidence.sha256', 'sha256': '5ec4955f9436281a4d4d36bc3e98ae8a90cbc92d1e28559eb5498d65077d46fa'}, {'entries': 62, 'path': 'step-d1c-regression-bjvlv5/runtime-evidence.sha256', 'sha256': '36a61f7c1ef391c9fec1964a3bfc068b8b33e2ee660b2921eaea6f5d4d3878f2'}, {'entries': 344, 'path': 'step-d1d-lL1azD/runtime-evidence.sha256', 'sha256': '04a736325ecdd321cdf4efd10c45f953d577433b8fb0e7248abc589fd85e3428'}, {'entries': 55, 'path': 'step-d2a-19OGCo/runtime-evidence.sha256', 'sha256': '081d691602cc72675cadadc46bba61f27880da62be017fa303f9032c3db55b1d'}, {'entries': 207, 'path': 'step-d2a-validator-QrsFSe/runtime-evidence.sha256', 'sha256': '74255d96eb8c1de262ac66e3bdf34ba485508062732dab78a0f3929749a2a45e'}, {'entries': 16, 'path': 'step-d2a-validator-publish-gw6FUo/runtime-evidence.sha256', 'sha256': '6c6742642cad4018ef4bdd7cb0016d33a69f6bd89bf8d82fd2098ecd2fa6d7a0'}, {'entries': 53, 'path': 'step-d2b-python-publication-c9C8BG/runtime-evidence.sha256', 'sha256': '2e82a0d7a5e0040ac98acd619fb93a5c0a7196f9afee6be228beb6df1f695f42'}, {'entries': 17, 'path': 'step-d2b-python-publication-publish-CUE9mZ/runtime-evidence.sha256', 'sha256': 'ea15de1f7a5e2a39b1d400889f03310bc628c6cf6e934067b06c3f4e01703186'}, {'entries': 124, 'path': 'step-d2c-metadata-QE36I7/runtime-evidence.sha256', 'sha256': '4b879686043739150df13e9b12c443432ddfdf025c594916e1c2b0d904a81f3e'}, {'entries': 210, 'path': 'step-d2c-node-publication-folJrA/runtime-evidence.sha256', 'sha256': 'e68cbb269df64a1d282693abed0f463eac014aedb3c16a7b58e55aa6d767835c'}, {'entries': 17, 'path': 'step-d2c-node-publication-publish-E91hN2/runtime-evidence.sha256', 'sha256': 'fa32006df2950ac73e082a94c95db5e58bd5142de2c5e3cbb5c495674da82e2d'}, {'entries': 847, 'path': 'step-d2d-crash-o1lJlb/runtime-evidence.sha256', 'sha256': '2188186495a9d117abc21e2eaa6e37fbeb29d939ea8e52beb8df248eb12fe6a9'}, {'entries': 5906, 'path': 'step-d2d-failures-wuUPOO/runtime-evidence.sha256', 'sha256': '4fd4374a1c2816bdaea89848215c69986b941e476bab521c18be0ff11fafd3d7'}, {'entries': 8583, 'path': 'step-d2e-cross-language-cNrgbq/runtime-evidence.sha256', 'sha256': '9466cb1e0f9ee21f56e0382568682c78ad36842b2954661d93b97a68f4092da3'}, {'entries': 63, 'path': 'step-d3a-python-callers-AJyueF/runtime-evidence.sha256', 'sha256': '600109dd23ced45273602539c3397dcdb57d99017dd7901cd3790f49d4fafe10'}, {'entries': 63, 'path': 'step-d3a-python-callers-FGeUmx/runtime-evidence.sha256', 'sha256': '21a37775300d4a23cb939bc8c12ac9366d9e6b6219883e8e53aec324a24bac0a'}, {'entries': 33, 'path': 'step-d3a-python-callers-publish-inspect-oQoPiC/runtime-evidence.sha256', 'sha256': '4907bf5f4151806dd2ef9cddf6968d9439731df6fb86ac3636e9aa7174408a1d'}, {'entries': 22, 'path': 'step-d3b-node-callers-publish-goY0i4/runtime-evidence.sha256', 'sha256': 'ec0eb077517dd4d417f75e3bf1573e7c2bcf1515d62304500f4562d8db7057ae'}, {'entries': 419, 'path': 'step-d3b-node-callers-recover-6sPPcb/runtime-evidence.sha256', 'sha256': 'ad84eacaec2d7d6397b379346daafbc6e3b20b29aebc52fb32cc54b56361b1a7'}, {'entries': 217, 'path': 'step-d3c-timers-VKNVt9/runtime-evidence.sha256', 'sha256': '4c8d238736b06777db2c20c2b7c99135b56ac4bd42bda19855cbff2a164d65bc'}, {'entries': 26, 'path': 'step-d3c-timers-publish-8sFYkf/runtime-evidence.sha256', 'sha256': 'f052fd4a3bf8651885bbc7eb6670d7754ee437c88b5a3c777ef3b76b1718703f'}, {'entries': 7, 'path': 'step-d3c-timers-publish-YY8czj/runtime-evidence.sha256', 'sha256': '4fbabc3d18588f92ff40480b32d2e62c7a8f2c3a19c814a2866625259d8b4ed6'}, {'entries': 9, 'path': 'step-d3d-baseline-70QZtZ/runtime-evidence.sha256', 'sha256': 'd30b6efd203c03fd2b021f39bf05500d1ccba8c32127b2268552808590cc4d6e'}, {'entries': 157, 'path': 'step-d3d-baseline-9reRWV/runtime-evidence.sha256', 'sha256': '0532ed1c8408cf9300fec7c7ab7d9a840aae84eb07097f9f4073e463f5c6c39a'}, {'entries': 78, 'path': 'step-d3d-baseline-V42bqz/runtime-evidence.sha256', 'sha256': '648eefdbeff16a728bef7e5a1478c7e6323696714b39eeb14c19b6fa183a08db'}, {'entries': 339, 'path': 'step-d3d-drain-LoFUfz/runtime-evidence.sha256', 'sha256': 'ec6af4dbe3d778f548a2fe0337e221233901b807dee9b58a8192cec0f284601f'}, {'entries': 38, 'path': 'step-d3d-drain-publish-3tNXa8/runtime-evidence.sha256', 'sha256': 'ce643d9c6b6576b8553e877983690b55647bc3a6e9057ee7ef7a7678015b664a'}, {'entries': 26, 'path': 'step-d3d-drain-recover-UAyHpV/runtime-evidence.sha256', 'sha256': '1c40d4b41cc9afd83599992d37040bec59fa9ef98d67cfd0ba8b982cbed16768'}, {'entries': 35, 'path': 'step-d3d-drain-recover-kVqDr8/runtime-evidence.sha256', 'sha256': 'c97926c4da4bdac5ee1e06f8540c073896f51edbf5ec8adc40b3718d87387d1f'}, {'entries': 400, 'path': 'step-d3e-baseline-TarTOn/runtime-evidence.sha256', 'sha256': '1ab1c2c6200b21b4ebbd0a32b5bb0b6e2f4ddf981686eeb6c970c6a21abaeefe'}, {'entries': 571, 'path': 'step-d3e-cleanup-J8rmL0/runtime-evidence.sha256', 'sha256': '3a97aac25c54d32fab35891b84875ec305e15f99e4621e127d5c32cfc11d91da'}, {'entries': 53, 'path': 'step-d3e-cleanup-publish-XP0bsn/runtime-evidence.sha256', 'sha256': '9120bf75fc6268882b76d1ba437b2a2e512e7cf3cd83cb2658649b454f037c13'}, {'entries': 169, 'path': 'step-d3f-integration-CSEYcq/runtime-evidence.sha256', 'sha256': 'fd26bb97f04ad8d7b56a977e2edc84ba64716ba4a776fced53fcaa1e98a79083'}, {'entries': 270, 'path': 'step-d3f-legacy-8I8ky0/runtime-evidence.sha256', 'sha256': '9d33a24e5cddef6e1b721e920ae923aab28dbfe68e3d4f9fd23375812f2e768b'}, {'entries': 67, 'path': 'step-d3f-legacy-publish-Cc8IaK/runtime-evidence.sha256', 'sha256': '4c780c326d38b9a54a0d3d4325cc198399e10916a1742e81efbc72f4f4c82460'}, {'entries': 139, 'path': 'step-d4-clean-install-mqzU2B/runtime-evidence.sha256', 'sha256': '2798fde76dcae387ae5473be460a6f2c620483ffcec6e130314c67e1f9d42025'}, {'entries': 110, 'path': 'step-d4-graph-r2-8vubZz/runtime-evidence.sha256', 'sha256': '95002a83129539d8cbd3912a9b938572492640772b46101494a6766a341ff391'}, {'entries': 67, 'path': 'step-d4-graph-t6ywv6/runtime-evidence.sha256', 'sha256': '93b446969baebdff6245ba2cb58e7a86f628635bcd0da0af2d5c68bacd2ec40a'}, {'entries': 98, 'path': 'step-d4-helper-removal-NInHeR/runtime-evidence.sha256', 'sha256': '0bc22ea5afef42e1f36051a48b1cefcf4cfe5867af537a1e4e644f56efa22b6a'}, {'entries': 118, 'path': 'step-d4-publish-euLevN/runtime-evidence.sha256', 'sha256': '6694d16c97c14e6722541682649b6a66ed7609723bd3f0c3ed66f8e0c047c3e4'}, {'entries': 23, 'path': 'step-d4-reference-review-jWsSkj/runtime-evidence.sha256', 'sha256': '5488d8c7e8ee0f6b17be2750a9a1066af0cbe7fbce4ef553bb358436acd0fcf8'}, {'entries': 104, 'path': 'step-d4-runtime-focused-WVHHg7/runtime-evidence.sha256', 'sha256': '4854233dc86addc92104eec60b411f3e53a362e7bc951bfc0fe89fd0bdc9b4ec'}, {'entries': 180, 'path': 'step-d4-runtime-focused-r2-stULRr/runtime-evidence.sha256', 'sha256': '30b9116b36d2a0c7ed878713534b0ca11e9a719d970eb6fb54f2820940925387'}, {'entries': 309, 'path': 'step-d4-runtime-hpo-zJ8heZ/runtime-evidence.sha256', 'sha256': '3f660762fbb57dc9b54e9f37483d6169ec8efc5b9266982550905ab04d1965f4'}, {'entries': 1194, 'path': 'step-d5-fault-callers-r2-KxXGpq/runtime-evidence.sha256', 'sha256': 'f6ff7cab0015816b1a1c6b450c6b565bda994603d82564a34e93f8cb2602f495'}, {'entries': 459, 'path': 'step-d5-fault-callers-sjYrfh/runtime-evidence.sha256', 'sha256': 'b87326c46928be2d0fc95f56ce96aec0d31ab6e71b967651ad0eebede2450e4b'}, {'entries': 680, 'path': 'step-d5-fault-drain-Huu0ZC/runtime-evidence.sha256', 'sha256': 'c7f0aa568fdcbe08854c4240352596fa525a3b5221bc63c899b382891bc23b8d'}, {'entries': 44, 'path': 'step-d5-fault-readers-JYCt9S/runtime-evidence.sha256', 'sha256': '54be4cfc7e6e79472033e19e4829bf964d07b218adef2ab69f7780a0b51b9fc9'}, {'entries': 1187, 'path': 'step-d5-fault-readers-r2-rJUNQV/runtime-evidence.sha256', 'sha256': 'c7698fc92c7145dc49256e1776d118d6fd32e99cd1268cadb25b17c9f91d8c5d'}, {'entries': 44, 'path': 'step-d5-fault-readers-vRn8Gk/runtime-evidence.sha256', 'sha256': 'f4822adfc522116b0d906a569749bce9be6b48f8dbd67c94dc69e74f6e648478'}, {'entries': 146, 'path': 'step-d5-fault-review-jVrglT/runtime-evidence.sha256', 'sha256': '0f46293900b988f2c55f0663ab4993ace9479c9916aede455a294cb383f68213'}, {'entries': 41, 'path': 'step-d5-fault-review-r2-DV1diu/runtime-evidence.sha256', 'sha256': '4f891e22436bb22d268cf1b221fa649ead6e76ece6bb7cb9fb2580ba20a024a4'}, {'entries': 317, 'path': 'step-d5-fault-review-r3-eLpLKy/runtime-evidence.sha256', 'sha256': 'e256b00ac1d122d3a12b961b840cc40e99d199d7652f8b54e846b60f1ddddab3'}, {'entries': 857, 'path': 'step-d5-fault-status-X5poWL/runtime-evidence.sha256', 'sha256': '2db35ed1f8b2c1f97158b5bc869e2c1446a7b9687e2092825bc432a2bcfa8749'}, {'entries': 670, 'path': 'step-d5-fault-terminal-cXiwj7/runtime-evidence.sha256', 'sha256': '68ca31c84707762bf26a4f9687f5cf710567e7d79800fda5c985af8d0e6290ec'}, {'entries': 278, 'path': 'step-d5-final-disposition-2TKB8S/runtime-evidence.sha256', 'sha256': '0ae7807c296ac00542fc7faf7068117dad3a79298cca419c5c6df573b1639173'}, {'entries': 207, 'path': 'step-d5-inventory-t9OA2F/runtime-evidence.sha256', 'sha256': '6d506dc4446cc781bb21cb0949d26f2960d75e07a06ee03a274bc5064404c723'}, {'entries': 293, 'path': 'step-d5-local-basic-kMc98R/runtime-evidence.sha256', 'sha256': '7a4dd7b76f013e40a44dc3142934a0abcd1305e50fdba0fe5fdcfb4851716e1e'}, {'entries': 251, 'path': 'step-d5-local-filesystem-process-Y0B8O2/runtime-evidence.sha256', 'sha256': '95e8a8c20e4c22e90c6a036275d773997b6a26b962c205c803d9d0ea9fed1bb3'}, {'entries': 267, 'path': 'step-d5-local-filesystem-process-r2-xWAWBj/runtime-evidence.sha256', 'sha256': '5ce006fd385d7d9edff0ccc5a40b1857669719f0386dcdebc3522b559e85b7b4'}, {'entries': 239, 'path': 'step-d5-local-legacy-service-utMJGb/runtime-evidence.sha256', 'sha256': '64790e3e915bbda7a74fbcb626b140c1c43da381082265d392ab5c13b901ac1d'}, {'entries': 191, 'path': 'step-d5-local-trial-dispatcher-f45uEY/runtime-evidence.sha256', 'sha256': '3561c1e178416f8c361f4d42362d4c571f157097d0154b71466a36dfb6ef9e6a'}, {'entries': 231, 'path': 'step-d5-local-trial-dispatcher-publish-piydP6/runtime-evidence.sha256', 'sha256': '3b0f72a1c4a01129e232122638695c93f3a666368799dc0d4e3c03d33199ea9e'}, {'entries': 254, 'path': 'step-d5-local-trial-dispatcher-r2-fr2ziF/runtime-evidence.sha256', 'sha256': '0217b8b13a4f8ad1fa3c852f31c9c20d83c379f7f6912b953d197ac3985ca7ae'}, {'entries': 217, 'path': 'step-d5-local-trial-dispatcher-r3-x74YQE/runtime-evidence.sha256', 'sha256': '393b1aa82a769e4d150f0362d9b9b51a064bcbf0b7a8b18e3858bf03fe853234'}, {'entries': 20, 'path': 'step-d5-local-trial-dispatcher-recover-CWmDqR/runtime-evidence.sha256', 'sha256': '86304e8564327116f9f313c5df36d17761e693d25f02e7d8ca110a93774e4421'}, {'entries': 218, 'path': 'step-d5-local-trial-dispatcher-recover-r2-J5e7IN/runtime-evidence.sha256', 'sha256': '0fcf101fe2275770ba32ceeda4de514fd5a5750704d945285770e693ad71238e'}, {'entries': 310, 'path': 'step-d5-local-v3-FdrmqO/runtime-evidence.sha256', 'sha256': 'c36a1fa06955ef8ad8326557a32284980fb16561be4257dd946e32b0d99ceab1'}, {'entries': 319, 'path': 'step-d5-node-regressions-SpUfw6/runtime-evidence.sha256', 'sha256': 'a9195cfc6b550f527e9257a4fcc42d94f904f9c694b9e6959ad2814275f39fd2'}, {'entries': 267, 'path': 'step-d5-node-regressions-correction-ypsZcl/runtime-evidence.sha256', 'sha256': '2cb9c70880472a822b636d819dab4d845b31e936d73f8b05a904307a4ebe5cdf'}, {'entries': 129, 'path': 'step-d5-node-regressions-inspect-AwbGFW/runtime-evidence.sha256', 'sha256': '74ee9753f1147dc6516431ac17c0ae190f647d58ed9b8b0d602519e42a74d32a'}, {'entries': 155, 'path': 'step-d5-node-regressions-publish-as3ChF/runtime-evidence.sha256', 'sha256': 'f40231dae6451a2bcaa4fcaa89b1762c45b2740b4b47c9c810e5719fa716322e'}, {'entries': 68, 'path': 'step-d5-node-regressions-r2-LzGt4F/runtime-evidence.sha256', 'sha256': 'ef855f5bba42adbc88f2b75a580abeb84aa39543dea6dec670ba3c876ceec763'}, {'entries': 764, 'path': 'step-d5-node-regressions-r3-lZJLwW/runtime-evidence.sha256', 'sha256': '0fadb9142dd5e7404b0c8120057c0f7957564f6679bdea5ddb0e92a8bbb79071'}, {'entries': 252, 'path': 'step-d5-python-core-candidate-XdmFjH/runtime-evidence.sha256', 'sha256': '81088a51fcbc00ce184785052736fc8204c697f7a9871db2a9acf76a9c9d9198'}, {'entries': 318, 'path': 'step-d5-python-core-inventory-ebfU3q/runtime-evidence.sha256', 'sha256': 'a62dead9225e014301effb223a115779f1db505d13184acd5b3dcec04d60d624'}, {'entries': 273, 'path': 'step-d5-python-core-publish-oWy2RR/runtime-evidence.sha256', 'sha256': '65af702640845ec515649fd63a2dbcc5e44f4164963ef9cc34a6f80a48a7fbe7'}, {'entries': 299, 'path': 'step-d5-python-core-runtime-m4bNRO/runtime-evidence.sha256', 'sha256': 'd6c4413d3556f23955f402ccba103ba2a393c1a0b65fd6564fd4d435324f16c6'}, {'entries': 317, 'path': 'step-d5-python-core-runtime-r2-CdDHMx/runtime-evidence.sha256', 'sha256': 'f1527ffd06c5b798ee7f1a33473df821c0b4cbecd345d3d4f6401d212c8aa0e4'}, {'entries': 240, 'path': 'step-d5-special-review-QqawdE/runtime-evidence.sha256', 'sha256': 'bec51c03d15deb31d822e01b58d9d8937ce7656a3b93fb2199ed2b6c48dee230'}, {'entries': 404, 'path': 'step-d6-audit-9ikvWp/runtime-evidence.sha256', 'sha256': 'e0aafb246780fad3acbbf5430ca296b0a3b68315071a85fbb5a19b3a2be76641'}, {'entries': 534, 'path': 'step-d6-hpo-fa7KTG/runtime-evidence.sha256', 'sha256': '0e101efb60a1fabcee5c0d8814bdf2e7d99e2eaeaaa8c1903189c449156e0226'}, {'entries': 624, 'path': 'step-d6-hpo-r2-BeeRjc/runtime-evidence.sha256', 'sha256': '309a376ec435788c22974161f12441d006517d98cf5ca4c36998acbb62b599f7'}, {'entries': 403, 'path': 'step-d6-hpo-recovery-8wKYdv/runtime-evidence.sha256', 'sha256': '803de9a079178dd0fda6c3d033df1c2cb35d019032570ef6fe49deeb5adde25c'}, {'entries': 419, 'path': 'step-d6-staging-oJcKxk/runtime-evidence.sha256', 'sha256': 'a98e24d61ec6154ff39e84cd444e9cb2899c25fc3d92b3e0b0e70549f64cdf48'}, {'entries': 862, 'path': 'step-d6-transition-VjHl6N/runtime-evidence.sha256', 'sha256': '83191ee463279fa9a7e2d5d2d2e6371dadcf93e65c197efecf516bfe479f981e'}]
copy_pins=[{'entries': 339, 'path': 'step-d3d-drain-recover-UAyHpV/original-runtime-evidence.sha256', 'sha256': 'ec6af4dbe3d778f548a2fe0337e221233901b807dee9b58a8192cec0f284601f'}, {'entries': 26, 'path': 'step-d3d-drain-recover-kVqDr8/failed-recovery-runtime-evidence.sha256', 'sha256': '1c40d4b41cc9afd83599992d37040bec59fa9ef98d67cfd0ba8b982cbed16768'}, {'entries': 339, 'path': 'step-d3d-drain-recover-kVqDr8/original-runtime-evidence.sha256', 'sha256': 'ec6af4dbe3d778f548a2fe0337e221233901b807dee9b58a8192cec0f284601f'}]
failure_pin=('step-a2-consumer-inventory-9NGihZ','145afc78c77538b5a15b5207094cdb9553ac22caa00485a2131148acd760f622','aca4c84a2d08993ea10658b6e33b30a67f42bc70af573d5dcf07f51e2044f9c4',7)
accepted_pin=('step-a2-consumer-inventory-r2-9QLfhw','09f9a1eb2e5c560f8939e3492e89c412ca07e3c30a20aed9a7da48c000425c8d','69174623449699b77f60a7810226b248709ed596c5dc0806357e61d4e037eefd',202)
sdk_pin=('step-a2-sdk-inventory-t5RIZi','5e48729adb7780980488007770c1d0326d7ede0bc90e6b9eda8f59958791fd3a','78942f904dd6bba0945e8afc42a04fcc298e8a15b5cfd0c2c90bf852d4b105d8',285)
stage_pin=('step-d6-staging-oJcKxk','a98e24d61ec6154ff39e84cd444e9cb2899c25fc3d92b3e0b0e70549f64cdf48','361b36c56a1d52c23fd2854ad54730cda85cd734283d05441253ea31b9df62f5',419)
b1_r1_pin=('step-b1a-legacy-runtime-XeOrmX','fe14b142a930ddf86dc06b33f38c0533d63cec479b193a65701eac05af93ea10','49491672914e351ce2fe8d10577957e4bfb7e09284b00e37e05590eca5d2f176',49)
b1_r2_pin=('step-b1a-legacy-runtime-r2-hzWgNK','5df7caf32c20743bb45fc1737bc8fcb5604697fc444bbffbe0c77e1fd17e19af','09a68251ad2a435243187f51c72821f3ee8977172f1760b8c83d0c7ecf5d6a73',56)
b1b_pin=('step-b1b-config-discovery-Zs7oql','4cbcb85a9c602134dfd342ec66fc68c34506be860c75d46d37ca53c19f9dbe80','326173f4a27ae60ee619c4319f078fb1aeca402e4fdc7c770c7e154e32f53176',70)
b2a_pin=('step-b2a-azure-auth-S2cZdJ','baf10bbe7d25775b059bf9365fc177c2729c1fe41c9c7ef99d9e0246b23984f9','a4673b360931d7f29570f2141da6036ba709293a425c4dc65113e99694803fdb',62)
b2b_pin=('step-b2b-azure-creation-ePQIPq','47a7da5f48eae861f3f9c8a15c7475fed9ed14a2af3c2d36186fda6923a9ad67','02749549639bb184b6944ff792d140f60adcc75fbf261847e99a5caf20d735d2',75)
b2c_r1_pin=('step-b2c-azure-upload-4KTCcX','aa37ae5d28989f8c8138dc67e2e018b3d6f46a4e96607b11bb0f53e5cf91439a','87c66daa42d85ad65b225746cd8c2f369731492c4bb5a15e7febb5dd63a3d068',137)
b2c_r2_pin=('step-b2c-azure-upload-r2-9jXVzc', 'f7a2897536d0c906e4fa85c533c9c033b0127df1e0a5dbb5daa658ad9bc05cd1', '91aa5572188b7bca5ad3db85086862631c9886130d28e8e1d16095eb664561df', 143)
b2d_pin=('step-b2d-azure-download-ppoBXy','21a3b463dfc5d219fc392113977fc6222cf2a2051e95c12edf6b3413beb91977','acd173f3fe21fc308b1e370c8f2d74fcd153638f0bb3ff690d96d3e209005e03',139)
b2e1_pin=('step-b2e1-azure-retry-nj7AaO', 'a6af79061b38e2b71ed8fbc76ff9159ca7ddca99620e3cac043a7bad0f77cd67', 'aef1e693684daf0c83a904bbaa07de9c98f84a0c2944b2556904def5963ce0a2', 102)
b2e2_r1_pin=('step-b2e2-azure-interruption-llzOA9', '585b72a09b001145efdb30f85423c93c48ccf2ed7f3db43b3bf973f05ba0fb49', 'd00dd414c150e0fd69903fb20f9c2e2061305b7326a433c3d5faa53a9f49ea95', 108)
b2e2_r2_pin=('step-b2e2-azure-interruption-r2-8xa0S3','8248516b69344d7cf90bce5577f3ddb7250c22fd97933ee52a6a82d6142bc739','959dce02dec5bd355b0caaaada4c2600d7f6f8d0bc79b2e486dbd1145d3ba1d6',129)
b2e3_r1_pin=('step-b2e3-azure-tls-proxy-5Xncph','8e62d41a9acda24f9dfe3f01ec134a7a6d37bedb44a712de8b779f388f88b5b1','c95e66bccf1f453d877777ca24dcf1b93bd992d3a7b3cb2e32b3c40d0eadb450',127)
b2e3_r2_pin=('step-b2e3-azure-tls-proxy-r2-UzO2pN','5166ced3da98f455974f1aade36298bad5ef2240cdb6a8874abf32730d07cf8b','7bc5239ad1589cd795a0108c29c9ba748eb17002ff52a462a0a36cdfefb30c7e',132)
b3a_pin=('step-b3a-kubernetes-auth-secrets-lGed2K','36ebd166a2a074d30f7af5151a2e08cad3e188be0cc52f09310062be48439ab9','d8c99aba22011ece9fede1e167df043cc11e7f55c20c836d818a54e0f41f1bdc',109)
maintenance_pin=('step-git-object-recovery-rlvoum75','b9e2a21f2976275f26b8e51027b99a0e594fb27946428bf8ef5e71849a307123','1659c700b8fdda1401909b4dee47cd68b20a2d997ef96c086b2e58b3ee14e223',43)
b3b_pin=('step-b3b-kubernetes-crd-U9JsIR', '4226a4bdb78dd4ef3feb9deadf76fc1678f59b320a66e02f51f1b3321cd4aee0', '246427a0271f04692ed7959b7148556922f97ec798e172a20855aeea574eba25', 120)
b3c1_pin=('step-b3c1-kubernetes-http-errors-S3F5sP','148c8a7b3643671268652bd446e4dfacbc3e6353e089173a797a939f47686427','9c27d784894fe1db3e10e594b8ff1107f2005e3833471f1acc4419eda9752b85',115)
b3c1b_pin=('step-b3c1-kubernetes-error-bodies-ceb3ok','bbce13ed4345993b7f747262544833dc97587196ffc3a45c6c1f03630cf49f01','6344309b627150f18b3f264bcf484bb5cc70d3bc8435e70d19095db855523a38',129)
b3c2a_pin=('step-b3c2a-kubernetes-auth-refresh-Bvu2bp','e36a0f5ae5b2402db0a1790540ba7d81be6bc63f675f17c91990199308edc090','4cc88f589b3b16e4c483a54bf3cf6582054400e5bcb536a7a8271f79cc8e76a8',131)
b3c2b_pin=('step-b3c2b-kubernetes-oidc-a0SP2L', '8d12978ac32f82271f1d0e7c8220ec60c4aa2c2b50aea0a66bd620041368e64b', 'a8b8dca13b47230e617e868e3d8afc35eb138f45a924f08a859cce9fc3686cec', 128)
b3c3a_pin=('step-b3c3a-kubernetes-network-sqjvTn','3fc4c68b8a14ab838d2c5a7df2459e8644fd2c8797d6938c220263743c2224d0','00ea8afbdf600e92dbf808b1693ae72cb6373e2f87940cb42a00415364f85f94',131)
b3c3b_pin=('step-b3c3b-kubernetes-tls-1uzhYH','400509f7200f2b4dddfc01fa79252a5d9b620349465f017b26d75fabe912e3c2','8c8661b57c1c58e61d658915930725d0315e7bce886abff72f9d810ad148dd4f',142)
b3c3c_pin=('step-b3c3c-kubernetes-redirect-proxy-pMUqka', '9b0fd13184b053cc4991055afc14b3833891adefc11f04e81e4ee419f840374b', '3b3b1672e5e2cbdec853689677e3897cc6b3e00ace7879715673e954f15322a9', 141)
b3c4_pin=('step-b3c4-kubernetes-helpers-ZMBlg4','1678e3aaac537c2965ec56f8b4ade4a1c3cdbf1d7b4ff3b2a3a8ac252c28e521','ea528f4e136015162cc43bebf142552aab157209bce1a5e646c613f168697a34',143)
b4a1_pin=('step-b4a1-azure-upload-wrappers-ttNxrf','1faa312675db111b97fd022fde1a6bb3c53f81a05a0bcb8ea7b7e59d2b86fc32','74f339ab44d0b9289876b69dcba91f700f198199a5289c5e7c27b15c832479a2',147)
b4a2_pin=('step-b4a2-azure-download-wrappers-IDkByR','6e3692b204ee7f116923729295efdf664977af0f73b0ee9d863fa81c61c31a3c','a54e89810cd7c8883be920789c10fd7a3d897b6c8c7ddc50e4e143efaa159232',154)
b4a3_pin=('step-b4a3-azure-transfer-cleanup-mcrpge','7634880f0421bd74b9b040432fc8b6a34b635574dfd0661f04166953a8fae19c','93bd5093d1821e3ce2f42e0f6946859d506c8514432729299956e6c6adec042b',161)
b4b1_pin=('step-b4b1-azure-upload-orchestration-P2whkr','65691fbb6f78ba43b6e8f4ae4a67a19ebcb5e890f14a3d1b18750158bd8ae12e','98ebfbaf061f6d2b51fc4b3f690f6ceab9581a50e9be9e29002c18f08918d01f',159)
b4b2_pin=('step-b4b2-azure-storage-provisioning-H7oIRJ','0805f345149d77a6b001ff39682b1ff97046ed561d7c58ce46f784e5111afa5e','1b196c9785379038fa077ea6e447c0773d3b9c590469d04f02754f1c88690191',163)
b4c1_pin=('step-b4c1-kubernetes-crd-factories-6zrkLJ','eef597517c0362655ef2f5c8dd690682804644b5244e1bd9e12eddd5b63f8952','926e5b97352e03ca5dfd53dc00c564800f60e8dbe10b28a38aabda215da6c97c',177)
b4c2_pin=('step-b4c2-kubernetes-resource-wrappers-QPpw7f','f6dc3239ff2cc7f75f3f226941e8ec481349bacb5e13ccb46fdbca919492043a','9dc9e961afeb639091dd5cff1d320d0135561e2bea4f8e798229ae34ccf78dee',171)
b4d1_pin=('step-b4d1-kubernetes-status-collectors-XLXE2C','141ac94937f67ee4a606da7891220b1f4e01d8971de29676c669011ec9b9e720','9a74df6db5476f2d67ab66fe8c253f7cf4f37a3dcb499874d1f59d326ed4d8ae',175)
b4d2_pin=('step-b4d2-kubernetes-reusable-polling-j6eFpj','bd211e1669ad76cb6650b60bfc91fbf50c74c26f5d506572975b5f341e74c752','2e564da3e70b1916124abcf8a4b83b809701259fcefd7d5e2dc04392a05d9bf1',179)
b4d3_pin=('step-b4d3-kubernetes-cleanup-SW0vcc', '137ddf65ca86919f5a87e0f8a0ee694104df7eaae110b4fbc4f247436f2edce4', '304db21b8a945cd6bde16e79f44294fa2dc386d91998d525117be841f64964e5', 183)
b4e1_pin=('step-b4e1-kubernetes-routing-fTVq17','24e075ffdb742bc49ad931f2873f083767bf50a517b878a09325b5f2807b263b','0b605abee9a211b931c3158d510425a61a3898552bbdc76ac8c83b9576d94527',187)
b4e2_pin=('step-b4e2-rest-assertions-vLYwEi','5ce8d97db3698713dccbf854d96bb7ed47f1e9354db25bcd8ca9c47067d7959f','ff577a78583b403e45a7ad55422ffae3a78f993f02ade822529c90c5ce5f0633',207)
b5a_pin=('step-b5a-kubernetes-caller-gaps-t0pxnS','d89579e103cc313524e06a6d914c8609d97cc91ab9b8ce0f1ffe8eda5fdabce9','34be68812fadc121c3b055385f4e991fff93ff7ac9e310d24b1d804af10b0445',195)

c1a_pin=('step-c1a-registry-candidates-DeBix3','ba7854a2171ef786f9026fd0bf5d3c8b6bc93f008c79bd91d0deecffd3ca23d3','99184a126b672e262f731f887cc4ded02b3c0ccd56c51eeb9d58853b37fd3957',241)

c1c1_pin=('step-c1c1-candidate-graphs-Di0uU7','b98cdc65aa701d026ac53f8a4393082c73d5ab0f184ddaec3ef080e6d60b437c','b6cd208a730df7a553c3a0a7b91029b8cdaf2c3ede46633ef40fd4667ef81884',253)
c1c2_r1_pin=('step-c1c2-transitive-packages-dLLMwN','cc85e22458ccf7e64f4a85c159f3cc3cdf40e90342b9a5f22659574d1a60431b','2cbbcac68940dea5ec1a650b3373ad3e2b817b15186fe6810289394051ca3370',334)

c1c2_r2_pin=('step-c1c2-transitive-packages-r2-Kh3ZBP','7fb876f90fb757ab79e809ecc42c2ff5013fda0a06211b03f5dfd808e9e60ad6','e262dea954030a50a63aa7f2babf6133b6dbde14732777dec33efc65f0a8c656',592)
c1c2_r3_pin=('step-c1c2-transitive-packages-r3-lrPewM','e2c435adc7d86e5ad55958debabb09016174df79578ee859f680c77e52bbf4f8','bca17063ec0c809b61fac598c18af86551d0f7807e4a01b5255711b72aa8ef10',604)

c1c2_r4_pin=('step-c1c2-transitive-packages-r4-GeBLz4','f5c69338c4c0fe6f215554b963a8c914d0a74a9d066df409560fc55c70c07aa0','e0540074b7ecfb01f10e5f340f64ff7fcec2dbff148ecd717183b1b6e9360f7c',874)

c2a1_pin=('step-c2a1-official-install-qjFUbe','c79c70c554cf9b74f8e9a9aa8ff53569e717cbef1bb3468632af80be3b535640','924989c5b36b8d9e59f7928e66ec6c23d39643dd197f00e4c0d6847a7d9fa840',247)
c2a2_r1_pin=('step-c2a2-module-types-2G98qW','ac8e152258c489c26848fcd90cf30588d97d3244b777ba2598e34bf0b659bb3a','5721c2e499fc3f898bc5e85c55963da1c8c21983abd48a7b34d96c6cf37f86f9',281)

c2a2_r2_pin=('step-c2a2-module-types-r2-tHJ8WG','a1b402fe55c9bdfb2684ef61ae73eeb66d51a80a358786e66b2987f3a2bd99ae','19ff05f58604eeaceadaff445e417ad24b4f9ec20b1bb6c574f1d62d2ebf34d9',295)
c2a3a_pin=('step-c2a3a-azure-api-nfm9W6','dec2950e4c216f7c2f7f7008f70e14a5ea5f2f134deed6923426fdc52d6109fb','37770e26699651921a690f978a44d8c0d54c5f0ab12fc9e26bf692b3b1820b25',235)
c2a3b_pin=('step-c2a3b-kubernetes-api-LF3c3N','41962d9fbc2f80d5b90c06c6d055c03d4fe4fbbeacb3de84fa75bfd2d9bb8dc5','9cfe5aa8d1f2f3f9f8ebf6dfdf2285718e3dbe7624c971d3fae507d39bfffa68',239)

c2a4a_pin=('step-c2a4a-kubernetes-credentials-xIwZVn', '9bc6007666692e48a37ce3936a5927148dc49935224f614aa4cde9228a88e013', 'e1dd35c06e34b7ca8d34996811c3e6dbfa91c5dfb2869dd9cc8d560bdf4906d0', 263)

c2a4b1_pin=('step-c2a4b1-kubernetes-oidc-discovery-iEN6w3', '7e85b67c8f53df88dcc61edbdaaf01ab53db8a73997be24b9890907113a674cc', 'c513e1fa80613831c55e89c69b69440d9019141dd5cb86f00a570a64203f1217', 276)
c2a4b2_r1_pin=('step-c2a4b2-kubernetes-oidc-refresh-mwG5FS','43f3d7ce6efb3b06113f9600a16f63e6bd08b311c5f08d7909cc255a749df408','8270f3c92a99e71f5082d270083d550b959888a6fe3deae589c4e26a0c088a0f',279)
c2a4b2_r2_pin=('step-c2a4b2-kubernetes-oidc-refresh-r2-4LKs4B','4234fa8853dc7308196316a1f1a16edfc5fca91efe74cd7f175ba61a017f51e6','1c0b1a811fd89ca68510b0cd7700e6f1b8362e94e9f65a8db81a8026cdb2432c',285)
c2a4b3a_pin=('step-c2a4b3a-kubernetes-oidc-custom-ca-z6eVjP','ba6434b3da3d4439a11d1459a30210ea948c5940a8fd466cab87d8f741eed859','22415721ea404e4b523e56a55d2093d8e324a06fee40e982c4ec6a69081b9108',277)

c2a4c1_pin=('step-c2a4c1-kubernetes-tls-188wOd','492026d51f79ba96f92be353b8b8e614dc7b971201ed72ca91f5438c4c4956ea','21354bde8114aced6cb62d42fbcfd81b15d279b87e89cd47052f98db9624051b',372)

c2a4c2_pin=('step-c2a4c2-kubernetes-proxy-redirect-svNsqd','533d74aac6f20b7dbb4fd5dd4c3ab6955679b3ad6973d248d51a8ee5e91eb2ef','dfba935244260d83d158f255683fefeee51cb565798bc37a070f8a3d04573313',375)

c2a4d1_pin=('step-c2a4d1-azure-tls-y2ldEG','1ad022631e9620b12e91c9ea8ed50acec501117090255880c1828ce8041bcf7a','efcc915439196bd868066824bb2b60aac1f78359cd52be44a20aa1b047131d14',340)

c2a4d2_pin=('step-c2a4d2-azure-proxy-redirect-Qv6hhu', '2474a427aaa88f7f8b7ddbbb18daf86306268bc3086584b72846d293c17cee5e', '6e2cadc2d3afa9a720ea5ffcb1f168d3b07528e663dc1331883f8374b0050817', 380)

c2a4d2b_pin=('step-c2a4d2b-azure-proxy-hostname-E3AR6w','c018dd4e94c1806d0aa5e93073ceba154efd507e43907d8d5cf91d33a9265560','7a3123c6399976c9eb5043f491ce2984c892fef919a7224bc376fc4206dcfeeb',394)

c2a5a_pin=('step-c2a5a-kubernetes-authenticator-1rYyLY', '62db71736820e4ba6313687e380fdd19098b572c45a84f633e731468dd77a509', 'ac1456f5b89200df4af072e8f333881a183f6f748d0c9196e7b9ffcba107918e', 327)
c2a5b1_pin=('step-c2a5b1-kubernetes-oidc-identity-Z2F2vj','adc26d7ab0781dad1672cfef5264cbe398667edf46cb2ca606cbf47077b124c1','18ded896ad3e10c29e41efc9f539b4ab655d1e58c5824f9f3d95ad42d78b8236',353)
c2a5b2_r1_pin=('step-c2a5b2-kubernetes-oidc-lifecycle-p0hXAe','4298f11cf44efc80c2031bf2a6ba1d848febfd9e304ca18f9a75132b7cd9f5e7','b89a1f483491a7f073d342151dd3294b3fb4be5acf9e1965963b3f8667a28e00',360)
c2a5b2_r2_pin=('step-c2a5b2-kubernetes-oidc-lifecycle-r2-spCaKJ','2fa6d165d466218848e02027378b5e85dff0c90a5dd8af42702fff4c76c5391c','7b31d49f8cb30f9aac7df7a7e63618c4045bd1579208f1083b826a2025bf8855',365)

c2a5b3_pin=('step-c2a5b3-kubernetes-oidc-scoped-transport-QTPzCd','00d9b33c5d496b828d51f772cf6cad22a4aa204b38eeb28c2d4c20151adb4d1a','fd838e5078ab32175046c8ae95b4aa836feaed268fff98959dcdb5cce0477133',361)

c2a5b4_pin=('step-c2a5b4-kubernetes-oidc-transport-faults-5yy1nI','296506b8efb71856d462202e15d11311921840275f673f91cb9e14eaa0fb70e2','fab3691ad70db61045361179fb78e6d0f1b85e60511e00cccd590a7ab2b54d89',377)

c2a5c1_pin=('step-c2a5c1-kubernetes-http-library-seam-9Fm1Fh','3bcc9076919409880bcb69382d33fcbf1f4f41de3b5cc79ff83ca52417e500c0','76d65212157c4916a507e4ca62d5f544bc527b805743f3c2ea56aeb301fbfb76',343)

c2a5c3_pin=('step-c2a5c3-kubernetes-proxy-policy-iYRivG', '628fea68fc3944d4a9ed0bd4072e98775e2e13baaeeb655f22b8abd54a95c18e', '206a3e387ab52cac4dfdeb07236f4a3e882c704c81d74c5444399bfdea8ddeb7', 460)
c2a5d1_r1_pin=('step-c2a5d1-azure-http-client-identity-rEWn34', '8e67a87ea09df633f42ddc0af2991f467ae713c1256fa6a4a7f36ffc4baa888d', '8b437d80aa60b834214d124b517e2fe52f7e7c375f9298042dda4b9e4acb95bd', 448)
c2a5d1_r2_pin=('step-c2a5d1-azure-http-client-identity-r2-NpDdfC','ee95f33784d7644a39f84ad0198f38406ec5d9994f4de8672a2836f812e2b62a','da8b16592247f0c0263f600165a00a2146fa5233236f3b2fb1b5b9e551a0f35b',465)

c2a5d2_pin=('step-c2a5d2-azure-redirect-policy-jup0f6','48398a15ca1fdf4173ffb9d9869562513a680bb2e5a89fdf51c1908f97d1ffd1','331967d50612011cea19ec81fc8e595bac56b53ca43f111e6e497858cd160028',483)
def need(ok,msg):
    if not ok: raise RuntimeError(msg)
def sha(b): return hashlib.sha256(b).hexdigest()
def digest(p):
    with p.open('rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()
def regular(p): return p.is_file() and not p.is_symlink()
def safe(d,n):
    pp=PurePosixPath(n)
    need(not pp.is_absolute() and pp.parts and '..' not in pp.parts and str(pp)==n and '\\' not in n,f'unsafe path {n}')
    for part in pp.parts:
        d=d/part; need(not d.is_symlink(),f'symlink {d}')
    need(regular(d),f'not regular {d}')
    return d
def manifest(p):
    out={}
    for line in p.read_text(encoding='utf-8').splitlines():
        m=re.fullmatch(r'([0-9a-f]{64}) [ *](.+)',line); need(m is not None,f'bad manifest {p}: {line}')
        h,n=m.groups(); n=n.removeprefix('./'); need(n not in out,f'duplicate entry {n}'); out[n]=h
    need(bool(out),f'empty manifest {p}')
    return out
def write(name,value): (run/name).write_text(json.dumps(value,indent=2,sort_keys=True)+'\n',encoding='utf-8')
def git(*args): return subprocess.check_output(['git','-C',str(repo),*args],stderr=subprocess.PIPE)
def gs(*args): return git(*args).decode().strip()
def blob(p): return git('show',base+':'+p)
def state():
    need(gs('rev-parse','HEAD')==base and gs('symbolic-ref','--short','HEAD')=='modernization/python-compatibility','unexpected integration checkout')
    need(not git('status','--porcelain=v1','--untracked-files=all'),'dirty checkout')
    need(gs('merge-base',base,topic)==base,'topic ancestry mismatch or missing object')
    need(set(gs('diff','--name-only',base,topic).splitlines())==docs,'unexpected topic diff')
    blobs={}
    for n,h in [('package.json','3900445946e7bcdb3a1b508f2049b670c4c03376'),('package-lock.json','148532094673d1149bcaedec0d7319fd4a62a75d'),('tsconfig.json','b3d2f5fabc9956597591d25e542ef28d89a3eab7')]:
        p=manager+n; need(gs('rev-parse',base+':'+p)==h==gs('rev-parse',topic+':'+p),'manifest/lock identity mismatch'); need(sha(blob(p))==digest(safe(repo,p)),'checkout bytes mismatch'); blobs[p]=h
    p=manager+'training_service/kubernetes/azureStorageClientUtils.ts'; need(gs('rev-parse',base+':'+p)==gs('rev-parse',topic+':'+p),'wrapper source changed'); need(sha(blob(p))==digest(safe(repo,p)),'wrapper source checkout mismatch'); blobs[p]=gs('rev-parse',base+':'+p); need(blobs[p]=='be959c9a5995c71054f62145bf91a3c418b1224a','unexpected wrapper blob')
    for rel,h in [
        ('training_service/kubernetes/kubernetesData.ts','baa76d514d0402793b3114b5401d1e750c942649'),
        ('training_service/kubernetes/kubernetesApiClient.ts','7409202745164a158b7f75b94d26060e804a96de'),
        ('training_service/kubernetes/kubernetesJobInfoCollector.ts','1a6ade5e31cf8c5b8996a104ba7c4d301724afb6'),
        ('training_service/kubernetes/kubeflow/kubeflowJobInfoCollector.ts','85ab91adb3d59e72d724ab1f689c76c72841ab2d'),
        ('training_service/kubernetes/frameworkcontroller/frameworkcontrollerJobInfoCollector.ts','44bf05cf47f1383aa77b8892ee5d9730aefccb9d'),
        ('training_service/kubernetes/kubeflow/kubeflowApiClient.ts','02a4a30e1f24adbb3ad0e1a5825b179f86e1a008'),
        ('training_service/kubernetes/frameworkcontroller/frameworkcontrollerApiClient.ts','64598f2ef5bbdb6fb289d46a8cc8684d6de05bcd'),
        ('training_service/kubernetes/kubernetesTrainingService.ts','4a7a552e4fd2550f9c7f621fb49846e3b1b02fc3'),
        ('training_service/reusable/environments/kubernetes/kubernetesEnvironmentService.ts','4d82f2c34e3d1e769f41afa50697222439c843fe'),
        ('training_service/reusable/environments/kubernetes/kubeflowEnvironmentService.ts','55623fb73e178ef45907b8b3c3ae0f3132153839'),
        ('training_service/reusable/environments/kubernetes/frameworkcontrollerEnvironmentService.ts','703577a086341fffa912a71654f00e10a8e6181a'),
        ('training_service/reusable/environment.ts','2874ab2104e3bda329a459a79696d4d32d8eea70'),
        ('common/utils.ts','f19c621aa1e1235e9ca16619c5b63439c4f307c1'),
        ('common/exec_command.ts','c8b01c617d6582ea0543ce52e75e9f58b75afc4c'),
        ('core/nnimanager.ts', 'c84736036311fdaa071b3e2b3f7d599cf3880271'),
        ('training_service/reusable/routerTrainingService.ts', '22d422d371c9ef46006ebc081c2486c91ae556e2'),
        ('training_service/reusable/trialDispatcher.ts', '12afaaf70db31c98a2941e810edb970938abab8c'),
        ('training_service/reusable/environments/environmentServiceFactory.ts', 'd445c2a483c91dad2b336537d8180a04d1b60ac1'),
        ('training_service/v3/compat.ts', '616ee4e914fe61a4897ef5323c1b0d442d31febb'),
        ('common/nniConfig.ts', '583690e71317e7a565dfcc5e1458a7069f35feb4'),
        ('training_service/common/util.ts', '9f5105f60d8fa5f98e0164384c25158042af4bc9'),
        ('training_service/reusable/gpuScheduler.ts', 'd685c9a25437646669ecefd3845cc7438900c480'),
        ('training_service/kubernetes/kubeflow/kubeflowTrainingService.ts', '86f009deca3c275649708dc80efc28ec076d2273'),
        ('training_service/kubernetes/frameworkcontroller/frameworkcontrollerTrainingService.ts', 'f21f39e8e6fa8e1b2e3779c3690ee0d1402a5b67')]:
        p=manager+rel; need(gs('rev-parse',base+':'+p)==h==gs('rev-parse',topic+':'+p),'caller source blob mismatch'); need(sha(blob(p))==digest(safe(repo,p)),'caller checkout mismatch'); blobs[p]=h
    return {'base':base,'topic':topic,'clean':True,'blobs':blobs,'documentation_diff':sorted(docs)}
c2a5c2_r1_pin=('step-c2a5c2-kubernetes-redirect-policy-1gE6uR', '91c66e2d0796c3480d23c74dc706e3ab8063161d967744123f8a3a96f2669ad1', '1f86d32a2d2333179ffd3bf9ffaf3b24649c1c7546cf1aa2a3141818c5cb12cb', 377)
c2a5c2_r2_pin=('step-c2a5c2-kubernetes-redirect-policy-r2-LLDF8W', 'b306459b2b12d38e7fad8b1026f3beff44338ccc786b499c785b1022b1e3197a', '2c050de9480400e600ff0ede41c21433379b8ff98a478b9962776eb9c6e5b472', 416)
c2a6a_r1_pin=('step-c2a6a-dependency-provenance-hsmXiU','d1e637680b6f03303ce6faa90404b2711acf8d44acd0ded154c18f318c55bdae','7904471b1f4850e75e8bbd3a28791cd80f60443cd80d3a527e4c79814b66bbfc',317)
c2a6a_r2_pin=('step-c2a6a-dependency-provenance-r2-KF9iD0','bb3173c21644f81c787603d63d09a79d09be2e372ea39b35657ebf869af72c06','ad9f42159167e0a0212db4ad29ef9915083b49a60ab8236dd32d44c40eeaa2d9',327)
c2b2a_pin=('step-c2b2a-five-direct-graph-mKZQln','74f191f4275ed592334e7ae7a6d4815cd9d416ec91ed1ff5a4a9cb156dc5c548','7b324f1eb29b882738b4f0abd354d9e3a3423c0f9bfb2410f573ba0268abefad',384)
c2b2b1_pin=('step-c2b2b1-five-direct-install-RKKRzk','c5993f6dcd833089260089910919bf518cb6ada4bcd61f6dbe4c29743bca6938','050de987f338daa629cb1b17191f1c07f5d63b62c5133eab3cbe4333809eb9f6',351)
c2b2b2_r1_pin=('step-c2b2b2-five-direct-types-xGGYNi','76bf37b5a4c1f5d6f63584505a8f59bb586006b35a832443b27b48a4504eba7c','133cbae9c22766dfe3e09fc45ab3d3ae3e2475b9cb6c964c69f1fe28d121b08b',353)
c2b2b2_r2_pin=('step-c2b2b2-five-direct-types-r2-Ka1AAq','c31f8e748f4580b6d3abfd31e281e1cbb5ca4a45d53e4a1aca8d961e0acbbaca','abfcc6507674d9c628fa46b01620f428c69dade632bdef1c20c144c0b3b0761c',368)
c2b2b3_pin=('step-c2b2b3-combined-auth-transport-kIm55n','cc8619980c93060dc7a22418f71618174b7fea07969999676db78c53ea3b542f','e094010477c31b5d013f2ae8a55470ec296b804d67a546fd1eb137c76256ef6b',428)
c2b2b4a_pin=('step-c2b2b4a-kubernetes-lifecycle-4hJqMH','e7ad01028c90c385eec49c20e327ef9a407043fd1fb8442e6e4e7dd02f9fb76a','595529baecbee15388a1badbfcee350c02dcf0a669376c76b0f85718d195b5dd',444)
c2b2b4b1_pin=('step-c2b2b4b1-kubernetes-bodies-HUJcKT','cfa315a9b7f6591c65176815c667d34259c5f7dc133ff332a064c534c041b916','4c210dfc574e09ce4d2dad314dc410ceede28aab6854c29bbb4fac6f41e5d93f',445)
c2b2b4b2_r1_pin=('step-c2b2b4b2-kubernetes-caller-signal-KkE9Im','c72956954190724b1381987512aabf4198893434e484ae2fa5cabbf00dde1e3d','88c8170f31ce4b2c82daa9e1cc373e7b3dc94a05e604151cd50d425db29ff79d',449)
c2b2b4b2_r2_pin=('step-c2b2b4b2-kubernetes-caller-signal-r2-OCq8Ep', 'eeae9ace36ae516379b64d3f293614ee5b997dafe7e160706dadc4cd800422c1', 'd53e79384e76a495737dd87962f25662a0b9d90ef87724cc7d005fc688a18b60', 454)
c2b2b4c1_pin=('step-c2b2b4c1-azure-binary-bodies-um80Xt','5cbdc272b888dd344411c7b5e5d28e4a97c344984881125cb916f52b6ee6d3ba','8436cc243db29c97c3fdc46d99ad81577d9bd36101fb7742567f4940804eb34f',445)
c2b2b4c2_pin=('step-c2b2b4c2-azure-live-stream-6gVBGP','71845fe24c7db69c8690c781bdf25098c5f7e972eceb66566244395423228833','66f6aab876431929435783fc6772c48e1681bcfbe1c4a2cb7032905eb0f181e0',455)
c2b2b4c3a_r1_pin=('step-c2b2b4c3a-azure-upload-factory-Skd9V4','fb284fa63ac5d8d73425ea9c2f8f944fa9d55dd653d9fd22b1c3744a5c0a02ed','9fd66cadd6d504e23cc431c0a226d77844caab691ee1cea5bedcdb8c418112fc',446)
c2b2b4c3a_r2_pin=('step-c2b2b4c3a-azure-upload-factory-r2-QXwpgn','32fddf03f3070fac43bce1d04f5028ceba8091ae953bf9bea34a56e58d1d33e6','e219039ad7510d3633e24b9ddf341270c49fb01002dd82fc6058c7d579d45375',389)
c2b2b4c3a_r3_pin=('step-c2b2b4c3a-azure-upload-factory-r3-iuLuFb','f667ad05a0251a40fadb6634368a7280a7ac3efb02236b56dc603cc4a0ad35cf','403ba3cc573c48875f6356a3e02ba9a25cc04cb75c1daef313ac5a133e10333f',364)
clock_diagnostic_pin=('step-c2b2b4c3a-clock-diagnostics-jx5o2D','aec4fe02777d244f9ca36f3848b827bcd311ba44e845581da8fe5d99698f903b','d7015bc6512942b116f5792a3297f2ded405e314eecbcda2a9613c6f2ffb294b',374)
clock_diagnostic_r2_pin=('step-c2b2b4c3a-clock-diagnostics-r2-LN1tEc','5274dd58c6eee42c9564d320c10a8c1f891797d3cc3cb394332eb84434d0e7df','0c6fdfebd4e5d485f1464b2321cce6c1585225dfd0c0be11f84d7adbf9b4d9ec',378)
clock_diagnostic_r3_pin=('step-c2b2b4c3a-clock-diagnostics-r3-pjTMKH','6f6c86d4b2bc4b1165f3df4cccf2a3ca4d40f9f21419587b73918d92e0eef5e2','2592163d37063d8808ddc495da55f82c8e5d5784b42c7928cc0661b82e9702da',376)
clock_diagnostic_r4_pin=('step-c2b2b4c3a-clock-diagnostics-r4-qTRkpX','4fa260f5605fe9356640702d4c4b9574eeddf1a06da315dbda7cdc7aa5021bbf','ed0660484865866b0237db08a3b50060abe99f0baf666fa4d0e7cd680ef5d8e3',386)
clock_diagnostic_r5_pin=('step-c2b2b4c3a-clock-diagnostics-r5-eJl61f', 'eb1c50a7eb0ba49906d0d43eafc00e0c157b7100d10e660bb20383ae00b29ee4', '7f24513180cf92bd3d1935344df03169d874ca33ec395c1d42316799dab3305e', 394)
c2b2b4c3a_r4_pin=('step-c2b2b4c3a-azure-upload-factory-r4-Q0I12Q','18ff189032c189b1d43dd1ac9d4ffd080e2ecc6a766f476a0a2d3b77a32f2e0d','bbc5777163ba72c58d4c421f7eb243cc6dea948fcccf11de79917c47591871ea',504)
c2b2b4c3b_pin=('step-c2b2b4c3b-azure-download-resume-bAqctC','3cbdc8465bb30484180b6ebfd40f544dee655e4e435e783c63026ff093a3d376','88c6f0c89b9a833e90abc93d6ba8431e9dc33dca21ac822cafb544d12a6c3bed',498)
c2b2b4c3c_pin=('step-c2b2b4c3c-azure-etag-ownership-85NWcR','62b0ce5a073aec1a7c35fe8cae105d976e8b019ed9379fc09e591038704d4e96','b75d02009979751dc1824eb86ad5dc240840d48f4491ddee0ab877ff2258c7e2',494)
c2b2b4c3d_pin=('step-c2b2b4c3d-azure-stream-applicability-Ki5KaO','13a5fe79aa4c3009e893a42ab34b987e709f112dbffa700aa40c186c80dcd1bc','7825027d00d08e922d5e3a4db281a050f6311463c232156ccb3ca533f253c727',434)

c2b2b4c3d1_pin=('step-c2b2b4c3d1-azure-local-file-upload-U2RNuG','09d28b9bb7d1e5867f4ed5cee6b66e3b625068e006c62b6687c2fec37fad18fd','e40c30bb969f60ed36a43bee33f05de36153b0ccc9f6a129fd735818b4bfe20a',508)

c2b2b4c3d2_pin=('step-c2b2b4c3d2-azure-download-destination-tQAXtj','59b58fee0bedda37fb1d8f58c6e06bb1370017e835a175ad027d26a02ac73012','9e40b6eeb54da3b55f577602d45cfb7168d9b69fe0f6fd8a7d07a8d592f35d3a',524)

c2b2b4c3d3_pin=('step-c2b2b4c3d3-azure-preheader-cancellation-LODK4Q','e1be9edff3ad9e9fd5f63be70c87622afac47a6d9a0598233655efb04d4b40fe','7d2ce961931a00690aec83f024d6429ac9c8562d2bda15d6b8a29420f05b0033',516)

def evidence(label):
    prior=[]; transport=[]; driver=None
    for n,mh,zh,count in [*pins,failure_pin,accepted_pin,sdk_pin,b1_r1_pin,b1_r2_pin,b1b_pin,b2a_pin,b2b_pin,b2c_r1_pin,b2c_r2_pin,b2d_pin,b2e1_pin,b2e2_r1_pin,b2e2_r2_pin,b2e3_r1_pin,b2e3_r2_pin,b3a_pin,maintenance_pin,b3b_pin,b3c1_pin,b3c1b_pin,b3c2a_pin,b3c2b_pin,b3c3a_pin,b3c3b_pin,b3c3c_pin,b3c4_pin,b4a1_pin,b4a2_pin,b4a3_pin,b4b1_pin,b4b2_pin,b4c1_pin,b4c2_pin,b4d1_pin,b4d2_pin,b4d3_pin,b4e1_pin,b4e2_pin,b5a_pin,c1a_pin,c1c1_pin,c1c2_r1_pin,c1c2_r2_pin,c1c2_r3_pin,c1c2_r4_pin,c2a1_pin,c2a2_r1_pin,c2a2_r2_pin,c2a3a_pin,c2a3b_pin,c2a4a_pin,c2a4b1_pin,c2a4b2_r1_pin,c2a4b2_r2_pin,c2a4b3a_pin,c2a4c1_pin,c2a4c2_pin,c2a4d1_pin,c2a4d2_pin,c2a4d2b_pin,c2a5a_pin,c2a5b1_pin,c2a5b2_r1_pin,c2a5b2_r2_pin,c2a5b3_pin,c2a5b4_pin,c2a5c1_pin,c2a5c2_r1_pin,c2a5c2_r2_pin,c2a5c3_pin,c2a5d1_r1_pin,c2a5d1_r2_pin,c2a5d2_pin,c2a6a_r1_pin,c2a6a_r2_pin,c2b2a_pin,c2b2b1_pin,c2b2b2_r1_pin,c2b2b2_r2_pin,c2b2b3_pin,c2b2b4a_pin,c2b2b4b1_pin,c2b2b4b2_r1_pin,c2b2b4b2_r2_pin,c2b2b4c1_pin,c2b2b4c2_pin,c2b2b4c3a_r1_pin,c2b2b4c3a_r2_pin,c2b2b4c3a_r3_pin,clock_diagnostic_pin,clock_diagnostic_r2_pin,clock_diagnostic_r3_pin,clock_diagnostic_r4_pin,clock_diagnostic_r5_pin,c2b2b4c3a_r4_pin,c2b2b4c3b_pin,c2b2b4c3c_pin,c2b2b4c3d_pin,c2b2b4c3d1_pin,c2b2b4c3d2_pin,c2b2b4c3d3_pin]:
        d=root/n; need(d.is_dir() and not d.is_symlink(),f'missing prior run {d}')
        ms=[p for p in d.iterdir() if regular(p) and p.name.endswith('.sha256') and digest(p)==mh]; need(len(ms)==1,f'pinned manifest missing {d}'); m=ms[0]; entries=manifest(m); need(len(entries)==count,'manifest count mismatch')
        for p,h in entries.items(): need(digest(safe(d,p))==h,f'artifact mismatch {d}/{p}')
        z=root/(n+'.zip'); exists=z.exists() or z.is_symlink()
        if exists:
            need(regular(z) and digest(z)==zh,f'ZIP identity mismatch {z}')
            with zipfile.ZipFile(z) as a:
                infos=a.infolist(); names=[i.filename for i in infos]
                need(len(names)==len(set(names)) and a.testzip() is None,'ZIP duplicate or CRC failure')
                need(all(not i.is_dir() and stat.S_IFMT(i.external_attr>>16) in (0,stat.S_IFREG) for i in infos),'nonregular ZIP member')
                mm=[x for x in names if PurePosixPath(x).name==m.name and sha(a.read(x))==mh]; need(len(mm)==1,'ZIP manifest missing'); prefix=mm[0][:-len(m.name)]; need(prefix in ('',n+'/'),'unexpected ZIP prefix')
                expected={prefix+k:v for k,v in entries.items()}; expected[mm[0]]=mh
                need(set(names)==set(expected),'ZIP coverage mismatch')
                for x,h in expected.items(): need(sha(a.read(x))==h,f'ZIP entry mismatch {x}')
        transport.append({'run':n,'present':exists,'sha256':zh if exists else None}); prior.append({'run':n,'manifest':m.name,'sha256':mh,'entries':entries})
        if n==pins[1][0]:
            ds=[p for p,h in entries.items() if h=='0cd9f75f940c49b6b8cefe80702b16b91717a51f4cecd54b45bdb3611d70693c']; need(len(ds)==1,'archived R2 driver missing'); driver=safe(d,ds[0]).read_bytes()
    write('a1-'+label+'.json',prior[:2]); write('a1-transport-'+label+'.json',transport[:2])
    write('a2-'+label+'.json',prior[2:5]); write('a2-transport-'+label+'.json',transport[2:5])
    write('b1a-'+label+'.json',prior[5:7]); write('b1a-transport-'+label+'.json',transport[5:7])
    write('b1b-'+label+'.json',prior[7:8]); write('b1b-transport-'+label+'.json',transport[7:8])
    write('b2a-'+label+'.json',prior[8:9]); write('b2a-transport-'+label+'.json',transport[8:9])
    write('b2b-'+label+'.json',prior[9:10]); write('b2b-transport-'+label+'.json',transport[9:10])
    write('b2c-r1-'+label+'.json',prior[10:11]); write('b2c-r1-transport-'+label+'.json',transport[10:11])
    write('b2c-r2-'+label+'.json',prior[11:12]); write('b2c-r2-transport-'+label+'.json',transport[11:12])
    write('b2d-'+label+'.json',prior[12:13]); write('b2d-transport-'+label+'.json',transport[12:13])
    write('b2e1-'+label+'.json',prior[13:14]); write('b2e1-transport-'+label+'.json',transport[13:14])
    write('b2e2-r1-'+label+'.json',prior[14:15]); write('b2e2-r1-transport-'+label+'.json',transport[14:15])
    write('b2e2-r2-'+label+'.json',prior[15:16]); write('b2e2-r2-transport-'+label+'.json',transport[15:16])
    write('b2e3-r1-'+label+'.json',prior[16:17]); write('b2e3-r1-transport-'+label+'.json',transport[16:17])
    write('b2e3-r2-'+label+'.json',prior[17:18]); write('b2e3-r2-transport-'+label+'.json',transport[17:18])
    write('b3a-'+label+'.json',prior[18:19]); write('b3a-transport-'+label+'.json',transport[18:19])
    write('maintenance-'+label+'.json',prior[19:20]); write('maintenance-transport-'+label+'.json',transport[19:20])
    write('b3b-'+label+'.json',prior[20:21]); write('b3b-transport-'+label+'.json',transport[20:21])
    write('b3c1-'+label+'.json',prior[21:22]); write('b3c1-transport-'+label+'.json',transport[21:22])
    write('b3c1b-'+label+'.json',prior[22:23]); write('b3c1b-transport-'+label+'.json',transport[22:23])
    write('b3c2a-'+label+'.json',prior[23:24]); write('b3c2a-transport-'+label+'.json',transport[23:24])
    write('b3c2b-'+label+'.json',prior[24:25]); write('b3c2b-transport-'+label+'.json',transport[24:25])
    write('b3c3a-'+label+'.json',prior[25:26]); write('b3c3a-transport-'+label+'.json',transport[25:26])
    write('b3c3b-'+label+'.json',prior[26:27]); write('b3c3b-transport-'+label+'.json',transport[26:27])
    write('b3c3c-'+label+'.json',prior[27:28]); write('b3c3c-transport-'+label+'.json',transport[27:28])
    write('b3c4-'+label+'.json',prior[28:29]); write('b3c4-transport-'+label+'.json',transport[28:29])
    write('b4a1-'+label+'.json',prior[29:30]); write('b4a1-transport-'+label+'.json',transport[29:30])
    write('b4a2-'+label+'.json',prior[30:31]); write('b4a2-transport-'+label+'.json',transport[30:31])
    write('b4a3-'+label+'.json',prior[31:32]); write('b4a3-transport-'+label+'.json',transport[31:32])
    write('b4b1-'+label+'.json',prior[32:33]); write('b4b1-transport-'+label+'.json',transport[32:33])
    write('b4b2-'+label+'.json',prior[33:34]); write('b4b2-transport-'+label+'.json',transport[33:34])
    write('b4c1-'+label+'.json',prior[34:35]); write('b4c1-transport-'+label+'.json',transport[34:35])
    write('b4c2-'+label+'.json',prior[35:36]); write('b4c2-transport-'+label+'.json',transport[35:36])
    write('b4d1-'+label+'.json',prior[36:37]); write('b4d1-transport-'+label+'.json',transport[36:37])
    write('b4d2-'+label+'.json',prior[37:38]); write('b4d2-transport-'+label+'.json',transport[37:38])
    write('b4d3-'+label+'.json',prior[38:39]); write('b4d3-transport-'+label+'.json',transport[38:39])
    write('b4e1-'+label+'.json',prior[39:40]); write('b4e1-transport-'+label+'.json',transport[39:40])
    write('b4e2-'+label+'.json',prior[40:41]); write('b4e2-transport-'+label+'.json',transport[40:41])
    write('b5a-'+label+'.json',prior[41:42]); write('b5a-transport-'+label+'.json',transport[41:42])
    write('c1a-'+label+'.json',prior[42:43]); write('c1a-transport-'+label+'.json',transport[42:43])
    write('c1c1-'+label+'.json',prior[43:44]); write('c1c1-transport-'+label+'.json',transport[43:44])
    write('c1c2-r1-'+label+'.json',prior[44:45]); write('c1c2-r1-transport-'+label+'.json',transport[44:45])
    write('c1c2-r2-'+label+'.json',prior[45:46]); write('c1c2-r2-transport-'+label+'.json',transport[45:46])
    write('c1c2-r3-'+label+'.json',prior[46:47]); write('c1c2-r3-transport-'+label+'.json',transport[46:47])
    write('c1c2-r4-'+label+'.json',prior[47:48]); write('c1c2-r4-transport-'+label+'.json',transport[47:48])
    write('c2a1-'+label+'.json',prior[48:49]); write('c2a1-transport-'+label+'.json',transport[48:49])
    write('c2a2-r1-'+label+'.json',prior[49:50]); write('c2a2-r1-transport-'+label+'.json',transport[49:50])
    write('c2a2-r2-'+label+'.json',prior[50:51]); write('c2a2-r2-transport-'+label+'.json',transport[50:51])
    write('c2a3a-'+label+'.json',prior[51:52]); write('c2a3a-transport-'+label+'.json',transport[51:52])
    write('c2a3b-'+label+'.json',prior[52:53]); write('c2a3b-transport-'+label+'.json',transport[52:53])
    write('c2a4a-'+label+'.json',prior[53:54]); write('c2a4a-transport-'+label+'.json',transport[53:54])
    write('c2a4b1-'+label+'.json',prior[54:55]); write('c2a4b1-transport-'+label+'.json',transport[54:55])
    write('c2a4b2-r1-'+label+'.json',prior[55:56]); write('c2a4b2-r1-transport-'+label+'.json',transport[55:56])
    write('c2a4b2-r2-'+label+'.json',prior[56:57]); write('c2a4b2-r2-transport-'+label+'.json',transport[56:57])
    write('c2a4b3a-'+label+'.json',prior[57:58]); write('c2a4b3a-transport-'+label+'.json',transport[57:58])
    write('c2a4c1-'+label+'.json',prior[58:59]); write('c2a4c1-transport-'+label+'.json',transport[58:59])
    write('c2a4c2-'+label+'.json',prior[59:60]); write('c2a4c2-transport-'+label+'.json',transport[59:60])
    write('c2a4d1-'+label+'.json',prior[60:61]); write('c2a4d1-transport-'+label+'.json',transport[60:61])
    write('c2a4d2-'+label+'.json',prior[61:62]); write('c2a4d2-transport-'+label+'.json',transport[61:62])
    write('c2a4d2b-'+label+'.json',prior[62:63]); write('c2a4d2b-transport-'+label+'.json',transport[62:63])
    write('c2a5a-'+label+'.json',prior[63:64]); write('c2a5a-transport-'+label+'.json',transport[63:64])
    write('c2a5b1-'+label+'.json',prior[64:65]); write('c2a5b1-transport-'+label+'.json',transport[64:65])
    write('c2a5b2-r1-'+label+'.json',prior[65:66]); write('c2a5b2-r1-transport-'+label+'.json',transport[65:66])
    write('c2a5b2-r2-'+label+'.json',prior[66:67]); write('c2a5b2-r2-transport-'+label+'.json',transport[66:67])
    write('c2a5b3-'+label+'.json',prior[67:68]); write('c2a5b3-transport-'+label+'.json',transport[67:68])
    write('c2a5b4-'+label+'.json',prior[68:69]); write('c2a5b4-transport-'+label+'.json',transport[68:69])
    write('c2a5c1-'+label+'.json',prior[69:70]); write('c2a5c1-transport-'+label+'.json',transport[69:70])
    write('c2a5c2-r1-'+label+'.json',prior[70:71]); write('c2a5c2-r1-transport-'+label+'.json',transport[70:71])
    write('c2a5c2-r2-'+label+'.json',prior[71:72]); write('c2a5c2-r2-transport-'+label+'.json',transport[71:72])
    write('c2a5c3-'+label+'.json',prior[72:73]); write('c2a5c3-transport-'+label+'.json',transport[72:73])
    write('c2a5d1-r1-'+label+'.json',prior[73:74]); write('c2a5d1-r1-transport-'+label+'.json',transport[73:74])
    write('c2a5d1-r2-'+label+'.json',prior[74:75]); write('c2a5d1-r2-transport-'+label+'.json',transport[74:75])
    write('c2a5d2-'+label+'.json',prior[75:76]); write('c2a5d2-transport-'+label+'.json',transport[75:76])
    write('c2a6a-r1-'+label+'.json',prior[76:77]); write('c2a6a-r1-transport-'+label+'.json',transport[76:77])
    write('c2a6a-r2-'+label+'.json',prior[77:78]); write('c2a6a-r2-transport-'+label+'.json',transport[77:78])
    write('c2b2a-'+label+'.json',prior[78:79]); write('c2b2a-transport-'+label+'.json',transport[78:79])
    write('c2b2b1-'+label+'.json',prior[79:80]); write('c2b2b1-transport-'+label+'.json',transport[79:80])
    write('c2b2b2-r1-'+label+'.json',prior[80:81]); write('c2b2b2-r1-transport-'+label+'.json',transport[80:81])
    write('c2b2b2-r2-'+label+'.json',prior[81:82]); write('c2b2b2-r2-transport-'+label+'.json',transport[81:82])
    write('c2b2b3-'+label+'.json',prior[82:83]); write('c2b2b3-transport-'+label+'.json',transport[82:83])
    write('c2b2b4a-'+label+'.json',prior[83:84]); write('c2b2b4a-transport-'+label+'.json',transport[83:84])
    write('c2b2b4b1-'+label+'.json',prior[84:85]); write('c2b2b4b1-transport-'+label+'.json',transport[84:85])
    write('c2b2b4b2-r1-'+label+'.json',prior[85:86]); write('c2b2b4b2-r1-transport-'+label+'.json',transport[85:86])
    write('c2b2b4b2-r2-'+label+'.json',prior[86:87]); write('c2b2b4b2-r2-transport-'+label+'.json',transport[86:87])
    write('c2b2b4c1-'+label+'.json',prior[87:88]); write('c2b2b4c1-transport-'+label+'.json',transport[87:88])
    write('c2b2b4c2-'+label+'.json',prior[88:89]); write('c2b2b4c2-transport-'+label+'.json',transport[88:89])
    write('c2b2b4c3a-r1-'+label+'.json',prior[89:90]); write('c2b2b4c3a-r1-transport-'+label+'.json',transport[89:90])
    write('c2b2b4c3a-r2-'+label+'.json',prior[90:91]); write('c2b2b4c3a-r2-transport-'+label+'.json',transport[90:91])
    write('c2b2b4c3a-r3-'+label+'.json',prior[91:92]); write('c2b2b4c3a-r3-transport-'+label+'.json',transport[91:92])
    write('c2b2b4c3a-clock-'+label+'.json',prior[92:93]); write('c2b2b4c3a-clock-transport-'+label+'.json',transport[92:93])
    write('c2b2b4c3a-clock-r2-'+label+'.json',prior[93:94]); write('c2b2b4c3a-clock-r2-transport-'+label+'.json',transport[93:94])
    write('c2b2b4c3a-clock-r3-'+label+'.json',prior[94:95]); write('c2b2b4c3a-clock-r3-transport-'+label+'.json',transport[94:95])
    write('c2b2b4c3a-clock-r4-'+label+'.json',prior[95:96]); write('c2b2b4c3a-clock-r4-transport-'+label+'.json',transport[95:96])
    write('c2b2b4c3a-clock-r5-'+label+'.json',prior[96:97]); write('c2b2b4c3a-clock-r5-transport-'+label+'.json',transport[96:97])
    write('c2b2b4c3a-r4-'+label+'.json',prior[97:98]); write('c2b2b4c3a-r4-transport-'+label+'.json',transport[97:98])
    write('c2b2b4c3b-'+label+'.json',prior[98:99]); write('c2b2b4c3b-transport-'+label+'.json',transport[98:99])
    write('c2b2b4c3c-'+label+'.json',prior[99:100]); write('c2b2b4c3c-transport-'+label+'.json',transport[99:100])
    write('c2b2b4c3d-'+label+'.json',prior[100:101]); write('c2b2b4c3d-transport-'+label+'.json',transport[100:101])
    write('c2b2b4c3d1-'+label+'.json',prior[101:102]); write('c2b2b4c3d1-transport-'+label+'.json',transport[101:102])
    write('c2b2b4c3d2-'+label+'.json',prior[102:103]); write('c2b2b4c3d2-transport-'+label+'.json',transport[102:103])
    write('c2b2b4c3d3-'+label+'.json',prior[103:104]); write('c2b2b4c3d3-transport-'+label+'.json',transport[103:104])
    need(len(prior)==104,'prior manifest count mismatch')
    need(sum(len(x['entries']) for x in prior[:19]+prior[20:])==29802 and len(prior[19]['entries'])==43,'prior PR26 artifact count mismatch')
    # Match original PATH + digest, not a global digest search. Copies remain
    # separately pinned; an intact copy cannot substitute for a missing original.
    old=root.parent/'pr25-validation-ZYJt8o'; need(old.is_dir() and not old.is_symlink(),'PR25 root missing')
    hist, copies = historical_metadata(old,driver,historical_pins,copy_pins)
    write('pr25-metadata-'+label+'.json',hist)
    write('pr25-retained-copies-'+label+'.json',copies)
    return prior,hist,copies,transport

def historical_metadata(old,driver,originals,copies):
    hs=set(re.findall(rb'(?<![0-9a-f])[0-9a-f]{64}(?![0-9a-f])',driver))
    need(len(originals)==96 and sum(x['entries'] for x in originals)==39848,'invalid original pin table')
    need(len({x['path'] for x in originals})==96 and len({x['sha256'] for x in originals})==96,'duplicate original pin')
    need(all(x['path'].endswith('/runtime-evidence.sha256') and x['sha256'].encode() in hs for x in originals),'original pin not anchored to A.1 R2 driver')
    need(len(copies)==3 and sum(x['entries'] for x in copies)==704,'invalid copy pin table')
    by_digest={x['sha256']:x['entries'] for x in originals}
    need(all(by_digest.get(x['sha256'])==x['entries'] for x in copies),'unanchored retained copy')
    need(len({x['path'] for x in [*originals,*copies]})==99,'duplicate path pin')
    def verify(rows):
        result=[]
        for x in rows:
            p=safe(old,x['path']); h=digest(p); count=len(manifest(p))
            need(h==x['sha256'] and count==x['entries'],f'historical manifest identity mismatch {p}')
            result.append({'path':x['path'],'sha256':h,'entries':count})
        return result
    actual=verify(originals); retained=verify(copies)
    # Detect an unexpected matching copy instead of silently ignoring it.
    expected={x['path'] for x in [*originals,*copies]}; matched=set()
    for d in sorted(old.iterdir()):
        if not d.name.startswith('step-'): continue
        need(d.is_dir() and not d.is_symlink(),f'nonregular historical run {d}')
        for p in sorted(d.iterdir()):
            if not p.name.endswith('.sha256'): continue
            need(regular(p),f'nonregular manifest {p}')
            if digest(p) in by_digest: matched.add(p.relative_to(old).as_posix())
    need(matched==expected,f'historical path set drift: missing={sorted(expected-matched)}, extra={sorted(matched-expected)}')
    return actual,retained

# Evidence and inventory helpers inherited from accepted A.2 collection.
def stage_evidence(label):
    n,mh,zh,count=stage_pin
    old=root.parent/'pr25-validation-ZYJt8o'
    d=old/n
    need(d.is_dir() and not d.is_symlink(),'D.6b run missing')
    m=safe(d,'runtime-evidence.sha256')
    need(digest(m)==mh,'D.6b manifest identity mismatch')
    entries=manifest(m); need(len(entries)==count,'D.6b manifest count mismatch')
    for p,h in entries.items(): need(digest(safe(d,p))==h,f'D.6b artifact mismatch {p}')
    z=old/(n+'.zip'); exists=z.exists() or z.is_symlink()
    if exists:
        need(regular(z) and digest(z)==zh,'D.6b ZIP identity mismatch')
        with zipfile.ZipFile(z) as a:
            info=a.infolist(); names=[i.filename for i in info]
            need(len(names)==len(set(names)) and a.testzip() is None,'D.6b ZIP duplicate/CRC failure')
            need(all(not i.is_dir() and stat.S_IFMT(i.external_attr>>16) in (0,stat.S_IFREG) for i in info),'D.6b ZIP nonregular member')
            mm=[x for x in names if PurePosixPath(x).name==m.name and sha(a.read(x))==mh]
            need(len(mm)==1,'D.6b ZIP manifest missing'); prefix=mm[0][:-len(m.name)]
            need(prefix in ('',n+'/'),'D.6b ZIP unexpected prefix')
            expected={prefix+k:v for k,v in entries.items()}; expected[mm[0]]=mh
            need(set(names)==set(expected),'D.6b ZIP coverage mismatch')
            for p,h in expected.items(): need(sha(a.read(p))==h,f'D.6b ZIP entry mismatch {p}')
    write('d6b-evidence-'+label+'.json',{'run':n,'manifest_sha256':mh,'entries':entries})
    write('d6b-transport-'+label+'.json',{'present':exists,'sha256':zh if exists else None})
    return d,entries

def checked_dir(d,rel):
    pp=PurePosixPath(rel)
    need(not pp.is_absolute() and pp.parts and '..' not in pp.parts and str(pp)==rel,'unsafe directory')
    for part in pp.parts:
        d=d/part
        need(d.is_dir() and not d.is_symlink(),f'missing or symlink directory {d}')
    return d

def stage_inventory(stage):
    out={}
    for directory,dirs,files in os.walk(stage,followlinks=False):
        dirs.sort(); files.sort()
        for name in sorted(dirs+files):
            p=Path(directory)/name; rel=p.relative_to(stage).as_posix(); s=p.lstat()
            row={'mode':stat.S_IMODE(s.st_mode)}
            if stat.S_ISLNK(s.st_mode): row.update(kind='symlink',target=os.readlink(p))
            elif stat.S_ISDIR(s.st_mode): row.update(kind='directory')
            elif stat.S_ISREG(s.st_mode):
                row.update(kind='file',size=s.st_size,sha256=digest(p))
                t=p.lstat(); need((s.st_dev,s.st_ino,s.st_size,s.st_mtime_ns,s.st_mode)==(t.st_dev,t.st_ino,t.st_size,t.st_mtime_ns,t.st_mode),f'file changed while hashing {rel}')
            else: raise RuntimeError(f'unexpected stage entry type {rel}')
            need(rel not in out,f'duplicate stage entry {rel}'); out[rel]=row
    return out


import datetime,platform,urllib.parse,time

def json_strict(raw):
    def pairs(xs):
        d={}
        for k,v in xs:
            need(k not in d,'duplicate JSON key '+k); d[k]=v
        return d
    return json.loads(raw,object_pairs_hook=pairs)

def toolchain():
    node=checked_dir(root.parent.parent,'node-v24.23.0-linux-x64')/'bin/node'
    need(regular(node) and digest(node)=='20cde0b1c49e2e26eb1807a4db216f18b015dd4c94e7a04fcab6b1bbaed35ec7','Node pin mismatch')
    cli=safe(node.parent.parent,'lib/node_modules/npm/bin/npm-cli.js')
    need(digest(cli)=='8e5f6f3429f8cdbe693cdc29904e9d5a7b127a494bd15c804bd54c7403bfcbe7','npm CLI pin mismatch')
    need(digest(safe(cli.parent.parent,'package.json'))=='7a9fb7144e75e759b715ed56a7bfb102382bb3282b96ecc2c6a3436336881c94','npm package pin mismatch')
    prior=json_strict(safe(root/c1c1_pin[0],'toolchain.json').read_bytes())
    need(prior['node_sha256']==digest(node) and prior['npm_cli_sha256']==digest(cli),'prior toolchain differs')
    return node,cli


# Shared accepted candidate manifest and graph validation helpers.
import signal
DIRECT={'@azure/storage-file-share':'12.33.0','@kubernetes/client-node':'2.0.2','undici':'8.14.1','openid-client':'6.9.1','jose':'6.3.1'}
EXTRA={k:v for k,v in DIRECT.items() if k not in ('@azure/storage-file-share','@kubernetes/client-node')}
LEGACY={'azure-storage','kubernetes-client','swagger-fluent','request','@types/request'}
SEVERITIES=('info','low','moderate','high','critical')

def candidate_manifest(base_m,official_m):
    proposed=json_strict(json.dumps(base_m))
    for key in ('azure-storage','kubernetes-client'):
        need(key in proposed['dependencies'],'legacy direct dependency missing '+key);del proposed['dependencies'][key]
    for key in ('request','@types/request'):
        need(key in proposed['devDependencies'],'legacy test dependency missing '+key);del proposed['devDependencies'][key]
    proposed['dependencies'].update({k:DIRECT[k] for k in ('@azure/storage-file-share','@kubernetes/client-node')})
    need(proposed==official_m,'accepted official manifest is not exact expected baseline transformation')
    for key in EXTRA:
        need(all(key not in official_m.get(group,{}) for group in ('dependencies','devDependencies','optionalDependencies','peerDependencies')),'new direct dependency already declared '+key)
    proposed['dependencies'].update(EXTRA)
    proposed['dependencies']=dict(sorted(proposed['dependencies'].items()))
    return proposed

def graph(manifest_obj,lock_obj):
    need(lock_obj.get('lockfileVersion')==2,'expected lockfile version 2')
    pkgs=lock_obj.get('packages');need(isinstance(pkgs,dict) and '' in pkgs,'lock packages missing root')
    for k in ('dependencies','devDependencies','optionalDependencies','peerDependencies'):
        need(pkgs[''].get(k,{})==manifest_obj.get(k,{}),'lock root declaration mismatch '+k)
    for loc,row in pkgs.items():
        need(isinstance(row,dict),'invalid lock record '+loc)
        if not loc:continue
        pp=PurePosixPath(loc);need(not pp.is_absolute() and str(pp)==loc and '..' not in pp.parts and '\\' not in loc and pp.parts[0]=='node_modules','unsafe lock location '+loc)
        need(isinstance(row.get('version'),str) and bool(row['version']),'missing locked version '+loc)
    return pkgs

def graph_delta(old,new):
    same=set(old)&set(new)
    changed={k:{'before':old[k],'after':new[k],'fields':sorted(f for f in set(old[k])|set(new[k]) if old[k].get(f)!=new[k].get(f) or (f in old[k])!=(f in new[k]))} for k in sorted(same) if old[k]!=new[k]}
    return {'added':{k:new[k] for k in sorted(set(new)-set(old))},'removed':{k:old[k] for k in sorted(set(old)-set(new))},'changed':changed,'unchanged':sorted(same-set(changed))}

def package_name(loc):
    p=PurePosixPath(loc).parts;i=max(j for j,x in enumerate(p) if x=='node_modules');return '/'.join(p[i+1:i+3] if p[i+1].startswith('@') else p[i+1:i+2])

def direct_check(pkgs,provenance):
    out={}
    for name,version in DIRECT.items():
        loc='node_modules/'+name;row=pkgs.get(loc,{})
        need(row.get('version')==version and not row.get('dev',False) and not row.get('link',False),'direct production resolution mismatch '+name)
        old=[x for x in provenance['packages'] if x['name']==name and x['version']==version]
        need(len(old)==1,'ambiguous accepted provenance for '+name)
        rec=old[0]['lock'];resolved=row.get('resolved');need(isinstance(resolved,str),'missing direct resolved URI '+name)
        need(row.get('integrity')==rec['integrity'] and sha(resolved.encode())==rec['resolved_sha256'],'direct tarball identity changed '+name)
        out[name]={'version':version,'location':loc,'integrity':row['integrity'],'resolved':resolved,'prior_location':old[0]['path']}
    return out

def audit_report(raw,pkgs,exitcode,production):
    obj=json_strict(raw);need(isinstance(obj,dict) and 'error' not in obj and obj.get('auditReportVersion')==2,'not a valid npm audit report')
    vul=obj.get('vulnerabilities');meta=obj.get('metadata',{}).get('vulnerabilities');need(isinstance(vul,dict) and isinstance(meta,dict),'missing audit records')
    counts={s:0 for s in SEVERITIES}
    for name,row in vul.items():
        need(isinstance(row,dict) and row.get('name')==name and row.get('severity') in counts,'invalid audit record '+name)
        counts[row['severity']]+=1
        nodes=row.get('nodes');need(isinstance(nodes,list) and bool(nodes) and all(isinstance(n,str) and n in pkgs for n in nodes),'audit nodes missing from lock '+name)
    need(all(meta.get(s)==n for s,n in counts.items()) and meta.get('total')==len(vul),'audit metadata counts disagree')
    need(exitcode in (0,1) and (exitcode==0)==(sum(counts[k] for k in ('low','moderate','high','critical'))==0),'audit exit does not match low-or-higher threshold')
    return obj

def audit_delta(old,new):
    a,b=old['vulnerabilities'],new['vulnerabilities'];both=set(a)&set(b)
    return {'added':sorted(set(b)-set(a)),'removed':sorted(set(a)-set(b)),'changed':sorted(k for k in both if a[k]!=b[k]),'unchanged':sorted(k for k in both if a[k]==b[k]),'counts_before':old['metadata']['vulnerabilities'],'counts_after':new['metadata']['vulnerabilities']}

# Installation-only candidate proof; no package entrypoint execution or native build.
import signal,base64,tarfile
DIRECT={'@azure/storage-file-share':'12.33.0','@kubernetes/client-node':'2.0.2','undici':'8.14.1','openid-client':'6.9.1','jose':'6.3.1'}

def lock_identity(row):
    return tuple(row.get(k) for k in ('version','resolved','integrity'))

def payload(inv,loc):
    prefix=loc+'/'
    return {p[len(prefix):]:{k:v for k,v in row.items() if k!='mode'} for p,row in inv.items() if p.startswith(prefix) and not p[len(prefix):].startswith('node_modules/') and p[len(prefix):]!='node_modules'}

def inspect_undici(pkgs):
    loc='node_modules/node-gyp/node_modules/undici'; row=pkgs[loc]
    need(row['version']=='6.29.2' and row.get('dev') is True and row.get('license')=='MIT' and row.get('engines')=={'node':'>=18.17'},'unexpected dev Undici metadata')
    r4=checked_dir(root,c1c2_r4_pin[0]); alt=json_strict(safe(r4,'adapter-graph-package-lock.json').read_bytes())['packages'][loc]
    need(lock_identity(alt)==lock_identity(row),'new dev identity differs from accepted alternative')
    entries=manifest(safe(r4,'runtime-evidence.sha256')); matches=[]
    for name in sorted(entries):
        if not re.fullmatch(r'package-metadata/[0-9]+/package\.json',name):continue
        data=json_strict(safe(r4,name).read_bytes())
        if data.get('name')=='undici' and data.get('version')=='6.29.2':matches.append((name,data))
    need(len(matches)==1,'ambiguous or missing reviewed Undici package manifest')
    name,data=matches[0];idx=name.split('/')[1];tar=safe(r4,'tarballs/'+idx+'.tgz')
    need('sha512-'+base64.b64encode(hashlib.sha512(tar.read_bytes()).digest()).decode()==row['integrity'],'reviewed dev tarball SRI mismatch')
    need(data.get('license')=='MIT' and data.get('engines')==row['engines'],'reviewed dev manifest metadata mismatch')
    scripts=data.get('scripts',{});need(not any(k in scripts for k in ('preinstall','install','postinstall')),'unexpected dev install lifecycle hook')
    license_name='package-metadata/'+idx+'/LICENSE';lic=safe(r4,license_name).read_bytes();need(b'MIT License' in lic or b'Permission is hereby granted' in lic,'reviewed MIT text missing')
    out={};files={}
    with tarfile.open(tar,'r:gz') as a:
        for m in a.getmembers():
            pp=PurePosixPath(m.name);need(not pp.is_absolute() and '..' not in pp.parts and pp.parts[0]=='package','unsafe tar member')
            if m.isdir():continue
            need(m.isfile(),'unexpected nonregular dev tar member');rel='/'.join(pp.parts[1:]);need(rel and rel not in files,'duplicate dev tar member')
            raw=a.extractfile(m).read();need(len(raw)==m.size,'tar member length mismatch');files[rel]={'sha256':sha(raw),'size':m.size}
    need(files.get('package.json',{}).get('sha256')==digest(safe(r4,name)) and files.get('LICENSE',{}).get('sha256')==sha(lic),'tar metadata mismatch')
    out={'location':loc,'record':row,'prior_alternative_record':alt,'reviewed_manifest':name,'reviewed_manifest_sha256':digest(safe(r4,name)),'tarball_sha256':digest(tar),'license_sha256':sha(lic),'scripts':scripts,'files':files}
    write('dev-undici-review.json',out);return out

def installed_projection(wd,pkgs,inv):
    hidden=json_strict(safe(wd,'node_modules/.package-lock.json').read_bytes());need(hidden.get('lockfileVersion') in (2,3),'unexpected hidden lock version');h=hidden['packages']
    expected=set(pkgs)-{'','node_modules/fsevents'}
    need(pkgs['node_modules/fsevents'].get('optional') is True and pkgs['node_modules/fsevents'].get('os')==['darwin'],'unexpected fsevents applicability')
    need(set(h)==expected,'hidden lock location mismatch: missing='+str(sorted(expected-set(h)))+' extra='+str(sorted(set(h)-expected)))
    actual=set();fixture_roots=set()
    # Only package-root/node_modules/package-root chains represent npm lock locations.
    # Embedded test fixture node_modules under arbitrary package subdirectories are payload.
    pattern=re.compile(r'node_modules/(?:@[^/]+/)?[^@./][^/]*(?:/node_modules/(?:@[^/]+/)?[^@./][^/]*)*')
    for p,r in inv.items():
        if r['kind']!='directory':continue
        parts=PurePosixPath(p).parts
        if len(parts)>=2 and parts[-2]=='node_modules' and not parts[-1].startswith(('@','.')) or len(parts)>=3 and parts[-3]=='node_modules' and parts[-2].startswith('@'):
            if pattern.fullmatch(p):actual.add(p)
            else:fixture_roots.add(p)
    need(actual==expected,'physical package root set mismatch: missing='+str(sorted(expected-actual))+' extra='+str(sorted(actual-expected)))
    write('embedded-node-modules-roots.json',sorted(fixture_roots))
    rows={}
    for loc in sorted(expected):
        row=pkgs[loc];m=safe(wd,loc+'/package.json');obj=json_strict(m.read_bytes());need(obj.get('version')==row['version'] and obj.get('name')==row.get('name',package_name(loc)),'installed manifest identity mismatch '+loc)
        need(lock_identity(h[loc])==lock_identity(row),'hidden lock identity mismatch '+loc)
        rows[loc]={'name':obj['name'],'version':obj['version'],'manifest_sha256':digest(m),'lock':{k:row.get(k) for k in ('version','resolved','integrity')},'hidden_lock':{k:h[loc].get(k) for k in ('version','resolved','integrity')}}
    for p,row in inv.items():
        if row['kind']=='symlink':
            dest=(wd/p).resolve(strict=True);need(dest.is_relative_to(wd) and dest.is_file() and not dest.is_symlink(),'unexpected installed symlink target '+p)
    return rows

NAMESPACE = r"""#!/usr/bin/env bash
set -euo pipefail
# Bring up only loopback in a fresh isolated network namespace.
python3 -I -B - "$1" <<'CHECK'
import json,sys,subprocess
from pathlib import Path
out=Path(sys.argv[1])
def state():
    return {'links':json.loads(subprocess.check_output(['ip','-j','link','show'])), 'routes4':json.loads(subprocess.check_output(['ip','-j','-4','route','show'])), 'routes6':json.loads(subprocess.check_output(['ip','-j','-6','route','show']))}
before=state(); assert [x['ifname'] for x in before['links']]==['lo'] and not before['routes4'] and not before['routes6']
subprocess.check_call(['ip','link','set','lo','up'])
after=state(); assert [x['ifname'] for x in after['links']]==['lo'] and 'UP' in after['links'][0]['flags']
assert all(x.get('dev')=='lo' and x.get('dst') in ('127.0.0.0/8','127.0.0.1','127.0.0.1/32','::1','::1/128') for x in after['routes4']+after['routes6'])
out.write_text(json.dumps({'before':before,'after':after},sort_keys=True)+'\n')
CHECK
shift
exec "$@"
"""


# Focused compiler and import proof; no network calls or production code.
CLOCK_MARGIN_NS=30_000_000_000
CLOCK_STABLE_NS=60_000_000_000
CLOCK_JUMP_NS=500_000_000
CLOCK_WAIT_NS=240_000_000_000
CLOCK_MAX_SAMPLE_GAP_NS=2_000_000_000

import base64, time, platform
DURATION_NS=120_000_000_000
JUMP_NS=500_000_000
GAP_NS=2_000_000_000

import ctypes

class Timex(ctypes.Structure):
    _fields_=[('modes',ctypes.c_uint),('offset',ctypes.c_long),('freq',ctypes.c_long),('maxerror',ctypes.c_long),('esterror',ctypes.c_long),('status',ctypes.c_int),('constant',ctypes.c_long),('precision',ctypes.c_long),('tolerance',ctypes.c_long),('tv_sec',ctypes.c_long),('tv_usec',ctypes.c_long),('tick',ctypes.c_long),('ppsfreq',ctypes.c_long),('jitter',ctypes.c_long),('shift',ctypes.c_int),('stabil',ctypes.c_long),('jitcnt',ctypes.c_long),('calcnt',ctypes.c_long),('errcnt',ctypes.c_long),('stbcnt',ctypes.c_long),('tai',ctypes.c_int),('reserved',ctypes.c_int*11)]

def timex_read():
    if platform.system()!='Linux' or platform.machine()!='x86_64' or platform.libc_ver()[0]!='glibc' or ctypes.sizeof(Timex)!=208 or Timex.tick.offset!=88 or Timex.status.offset!=40:
        return {'status':'UNAVAILABLE','reason':'unsupported ABI'}
    try:
        fn=ctypes.CDLL(None,use_errno=True).adjtimex
        fn.argtypes=[ctypes.POINTER(Timex)];fn.restype=ctypes.c_int
        obj=Timex()  # modes=0 is strictly a read-only query.
        rc=fn(ctypes.byref(obj))
        if rc<0: return {'status':'UNAVAILABLE','errno':ctypes.get_errno()}
        return {'status':'COLLECTED','return':rc,'tick_us':obj.tick,'frequency_scaled_ppm':obj.freq,'frequency_ppm':obj.freq/65536,'kernel_status':obj.status,'offset':obj.offset,'maxerror':obj.maxerror,'esterror':obj.esterror}
    except (OSError,AttributeError) as e: return {'status':'UNAVAILABLE','reason':type(e).__name__}

def clock_rate_comparison(rows):
    if len(rows)<2 or not all('raw_ns' in r for r in rows): return {'status':'UNAVAILABLE'}
    a,b=rows[0],rows[-1]; raw=b['raw_ns']-a['raw_ns']; adjusted=b['monotonic_ns']-a['monotonic_ns']
    if raw<=0 or adjusted<=0: return {'status':'UNSTABLE','reason':'nonpositive elapsed'}
    return {'status':'STABLE_IN_SAMPLE' if abs(adjusted-raw)<=JUMP_NS else 'UNSTABLE','raw_elapsed_ns':raw,'adjusted_elapsed_ns':adjusted,'delta_ns':adjusted-raw,'adjusted_raw_ratio':adjusted/raw}

def sample():
    m1=time.monotonic_ns(); wall=time.time_ns(); m2=time.monotonic_ns()
    row={'monotonic_ns':(m1+m2)//2,'wall_ns':wall,'bracket_ns':m2-m1}
    for key,constant in [('raw_ns','CLOCK_MONOTONIC_RAW'),('boottime_ns','CLOCK_BOOTTIME')]:
        if hasattr(time,constant): row[key]=time.clock_gettime_ns(getattr(time,constant))
    row['timex']=timex_read()
    return row

def analyze(rows, mono='monotonic_ns', wall='wall_ns'):
    if len(rows)<2: return {'status':'INSUFFICIENT','samples':len(rows),'jumps':[],'gaps':[]}
    first=rows[0]; jumps=[]; gaps=[]; max_drift=0; start=first[mono]; longest=0
    for i,(a,b) in enumerate(zip(rows,rows[1:]),1):
        elapsed=b[mono]-a[mono]; drift=b[wall]-a[wall]-elapsed
        cumulative=b[wall]-first[wall]-(b[mono]-first[mono]);max_drift=max(max_drift,abs(cumulative))
        if elapsed<=0 or elapsed>GAP_NS: gaps.append({'index':i,'elapsed_ns':elapsed})
        if abs(drift)>JUMP_NS or b[wall]<a[wall]: jumps.append({'index':i,'elapsed_ns':b[mono]-first[mono],'drift_ns':drift,'wall_delta_ns':b[wall]-a[wall]})
        if elapsed<=0 or elapsed>GAP_NS or abs(drift)>JUMP_NS or b[wall]<a[wall]:
            longest=max(longest,a[mono]-start);start=b[mono]
    longest=max(longest,rows[-1][mono]-start)
    return {'status':'UNSTABLE' if jumps or gaps or max_drift>JUMP_NS else 'STABLE_IN_SAMPLE','samples':len(rows),'elapsed_ns':rows[-1][mono]-first[mono],'jumps':jumps,'gaps':gaps,'max_abs_cumulative_drift_ns':max_drift,'longest_interval_without_jump_or_gap_ns':longest}

def read_local(path):
    try: return {'value':Path(path).read_text().strip()[:4096]}
    except OSError as e: return {'error':type(e).__name__,'errno':e.errno}

def query(argv):
    try:
        p=subprocess.run(argv,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=8,check=False,text=True,errors='replace')
        # Only selected properties/status codes or kernel clock information are requested.
        return {'exit':p.returncode,'stdout':p.stdout[:8192],'stderr_present':bool(p.stderr)}
    except (OSError,subprocess.TimeoutExpired) as e: return {'error':type(e).__name__}

def linux_status():
    root='/sys/devices/system/clocksource/clocksource0/'
    return {'kernel_release':platform.release(),'architecture':platform.machine(),'clocksource':read_local(root+'current_clocksource'),'available_clocksources':read_local(root+'available_clocksource'),
      'timedatectl':query(['timedatectl','show','-p','NTPSynchronized','-p','NTP','-p','CanNTP','-p','LocalRTC']),
      'services':{n:query(['systemctl','is-active',n]) for n in ('systemd-timesyncd.service','chrony.service','chronyd.service','ntp.service','ntpsec.service')},
      'timesyncd_unit':query(['systemctl','show','systemd-timesyncd.service','-p','ActiveState','-p','SubState','-p','UnitFileState','-p','Restart','-p','NRestarts','-p','Result','-p','TriggeredBy','-p','ActiveEnterTimestampMonotonic','-p','InactiveEnterTimestampMonotonic']),
      'adjtimex':query(['adjtimex','--print']),'timex_readonly':timex_read(),'hyperv_timesync_implicit':read_local('/sys/module/hv_utils/parameters/timesync_implicit')}

# Windows sampler runs independently of the Linux sampler. Its Stopwatch is
# not assumed to share the Linux monotonic epoch. Only wall-clock jumps within
# each series and overlapping UTC windows are compared; no exact host/guest
# offset is inferred. No network sync or service changes.
WIN_PS=r'''
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$s=[Diagnostics.Stopwatch]::StartNew()
$freq=[Diagnostics.Stopwatch]::Frequency
$epoch=621355968000000000L
$svc=Get-Service -Name W32Time -ErrorAction SilentlyContinue
$meta=@{kind='metadata';frequency=$freq;time_service_status= $(if($svc){[string]$svc.Status}else{'unavailable'})}
[Console]::WriteLine(($meta|ConvertTo-Json -Compress))
while($true){
  $m=$s.ElapsedTicks
  $w=[DateTime]::UtcNow.Ticks-$epoch
  [Console]::WriteLine((@{kind='sample';elapsed_ticks=$m;utc_ticks=$w}|ConvertTo-Json -Compress))
  if($s.Elapsed.TotalSeconds -ge 125){break}
  Start-Sleep -Milliseconds 250
}
'''

def windows_rows(path):
    meta=None;rows=[];bad=0
    for line in path.read_text(encoding='utf-8-sig',errors='replace').splitlines():
        try:
            x=json.loads(line)
            if x['kind']=='metadata' and meta is None and int(x['frequency'])>0: meta=x
            elif x['kind']=='sample' and meta:
                rows.append({'monotonic_ns':int(x['elapsed_ticks'])*1_000_000_000//int(meta['frequency']),'wall_ns':int(x['utc_ticks'])*100})
            else: bad+=1
        except (ValueError,TypeError,KeyError): bad+=1
    return meta,rows,bad

def service_off(status):
    service=status.get('services',{}).get('systemd-timesyncd.service',{})
    implicit=status.get('hyperv_timesync_implicit',{}).get('value')
    return implicit in ('Y','1') and service.get('exit')==3 and service.get('stdout','').strip()=='inactive'

def sample_service_state():
    return {'services':{'systemd-timesyncd.service':query(['systemctl','is-active','systemd-timesyncd.service'])},'hyperv_timesync_implicit':read_local('/sys/module/hv_utils/parameters/timesync_implicit')}

# Fixed, prospectively defined settling period. Retain every sample, including
# transient frequency changes. No stability claim is made for this interval.
# Use RAW elapsed time for settling, then run the original full confirmation.
SETTLING_NS=90_000_000_000

def settling_observation(duration=SETTLING_NS):
    initial=linux_status()
    write('settling-status-before.json',initial)
    need(service_off(initial),'service-off setting absent before settling')
    rows=[]
    with (run/'settling-clock.jsonl').open('x',encoding='utf-8') as f:
        while True:
            row=sample();row['service_state']=sample_service_state()
            rows.append(row);f.write(json.dumps(row,sort_keys=True)+'\n');f.flush()
            need(service_off(row['service_state']),'service-off setting changed during settling')
            need(row.get('timex',{}).get('status')=='COLLECTED' and 'raw_ns' in row and 'boottime_ns' in row,'settling clock reference unavailable')
            if len(rows)>1:
                raw_delta=row['raw_ns']-rows[-2]['raw_ns']
                need(0<raw_delta<=GAP_NS,'settling raw clock sampling gap or reversal')
            if row['raw_ns']-rows[0]['raw_ns']>=duration: break
            time.sleep(.25)
    final=linux_status()
    write('settling-status-after.json',final)
    need(service_off(final),'service-off setting absent after settling')
    result={'classification':'fixed_settling_not_acceptance','required_raw_elapsed_ns':duration,
            'samples':len(rows),'all_observed_off':True,'linux':analyze(rows),
            'alternate_references':{k:analyze(rows,mono=k) for k in ('raw_ns','boottime_ns')},
            'adjusted_raw_rate':clock_rate_comparison(rows)}
    write('settling-summary.json',result)
    return result

def collect_clock_diagnostics(duration=DURATION_NS, windows=True):
    initial_status=linux_status()
    write('linux-clock-status-before.json',initial_status)
    need(service_off(initial_status),'service-off experiment not established: require Hyper-V implicit sync enabled and systemd-timesyncd inactive; no changes made by driver')
    exe=shutil.which('powershell.exe') if windows else None
    proc=None; out=run/'windows-clock.jsonl'; win={'status':'UNAVAILABLE','reason':'PowerShell interop not found or disabled'}
    start=sample(); rows=[]
    if exe:
        try:
            encoded=base64.b64encode(WIN_PS.encode('utf-16le')).decode('ascii')
            with out.open('xb') as f, (run/'windows-clock.stderr').open('xb') as err:
                proc=subprocess.Popen([exe,'-NoLogo','-NoProfile','-NonInteractive','-EncodedCommand',encoded],stdout=f,stderr=err,stdin=subprocess.DEVNULL)
            win={'status':'STARTED','launch_linux_sample':start}
        except OSError as e: win={'status':'UNAVAILABLE','reason':type(e).__name__}
    try:
        with (run/'linux-clock.jsonl').open('x',encoding='utf-8') as f:
            while True:
                row=sample();row['service_state']=sample_service_state();rows.append(row);f.write(json.dumps(row,sort_keys=True)+'\n');f.flush()
                if row['monotonic_ns']-rows[0]['monotonic_ns']>=duration: break
                time.sleep(.25)
    finally:
        if proc is not None:
            try: win['exit']=proc.wait(timeout=25)
            except subprocess.TimeoutExpired:
                proc.kill();win['exit']=proc.wait(timeout=10);win['timed_out']=True
    final_status=linux_status()
    write('linux-clock-status-after.json',final_status)
    linux=analyze(rows)
    alt={k:analyze(rows,mono=k) for k in ('raw_ns','boottime_ns') if all(k in r for r in rows)}
    if proc is not None:
        meta,wr,bad=windows_rows(out);win.update(metadata=meta,invalid_lines=bad,analysis=analyze(wr))
        win['status']='COLLECTED' if win['exit']==0 and bad==0 and len(wr)>1 and win['analysis']['elapsed_ns']>=120_000_000_000 else 'INCOMPLETE'
        if wr: win['utc_window_ns']=[wr[0]['wall_ns'],wr[-1]['wall_ns']]
    result={'status':'COLLECTED_NOT_ACCEPTED','classification':'read-only-host-clock-diagnostics','linux':linux,'linux_alternate_reference':alt,'linux_utc_window_ns':[rows[0]['wall_ns'],rows[-1]['wall_ns']],'windows':win,'sdk_executed':False,'limits':['Clock source attribution requires review; no clock changes or sync requested.','Windows interop may be unavailable; independent clocks have unrelated monotonic epochs.','A stable sample is not Azure feasibility or permanent OS stability.']}
    result['adjusted_raw_rate']=clock_rate_comparison(rows)
    result['timex_samples_collected']=sum(r.get('timex',{}).get('status')=='COLLECTED' for r in rows)
    result['postchange_disposition']='STABLE_IN_SAMPLE' if linux['status']=='STABLE_IN_SAMPLE' and len(alt)==2 and all(v['status']=='STABLE_IN_SAMPLE' for v in alt.values()) and result['adjusted_raw_rate']['status']=='STABLE_IN_SAMPLE' and win.get('status')=='COLLECTED' and win['analysis']['status']=='STABLE_IN_SAMPLE' else 'UNSTABLE_OR_INCOMPLETE'
    observed_off=service_off(initial_status) and service_off(final_status) and all(service_off(r['service_state']) for r in rows)
    result['service_off_experiment']={'initial':service_off(initial_status),'final':service_off(final_status),'samples':len(rows),'samples_inactive_with_implicit_sync':sum(service_off(r['service_state']) for r in rows),'all_observed_off':observed_off}
    if not observed_off or result['timex_samples_collected']!=len(rows): result['postchange_disposition']='UNSTABLE_OR_INCOMPLETE'
    write('clock-diagnostic-summary.json',result)
    return result


# Retain the original certificate/host checks and require service-off state at each subsequent guard.
def clock_sample():
    row=sample()
    row['service_state']=sample_service_state()
    if not (service_off(row['service_state']) and row.get('timex',{}).get('status')=='COLLECTED' and 'raw_ns' in row and 'boottime_ns' in row):
        write('sdk-clock-reference-failure.json',row)
        need(False,'controlled service-off state or clock reference lost during SDK validation')
    return row

def clock_drift(a,b):
    return (b['wall_ns']-a['wall_ns'])-(b['monotonic_ns']-a['monotonic_ns'])

def clock_valid(sample,not_before,not_after):
    return not_before+CLOCK_MARGIN_NS <= sample['wall_ns'] <= not_after-CLOCK_MARGIN_NS

def clock_consistent(a,b):
    if not (b['monotonic_ns']>=a['monotonic_ns'] and b['wall_ns']>=a['wall_ns'] and abs(clock_drift(a,b))<=CLOCK_JUMP_NS):
        return False
    return all(k in a and k in b and b[k]>=a[k] and abs((b['wall_ns']-a['wall_ns'])-(b[k]-a[k]))<=CLOCK_JUMP_NS for k in ('raw_ns','boottime_ns'))

def readiness_step(previous, stable, now, not_before, not_after):
    # Require a full uninterrupted, valid-margin interval, not merely a stable
    # interval before the margin becomes valid. A long sample gap cannot prove
    # continuous readiness. Runtime guard thresholds are unchanged.
    consistent=clock_consistent(previous,now) and (stable is None or clock_consistent(stable,now))
    valid=clock_valid(now,not_before,not_after)
    gap_ok=0 <= now['monotonic_ns']-previous['monotonic_ns'] <= CLOCK_MAX_SAMPLE_GAP_NS
    if not valid:
        stable=None
    elif stable is None or not consistent or not gap_ok:
        stable=now
    ready=now if stable is not None and now['monotonic_ns']-stable['monotonic_ns']>=CLOCK_STABLE_NS else None
    return stable,ready,consistent,valid,gap_ok

# Separate fail-fast host clock check before creating a disposable copy or TLS
# fixtures. This does not substitute for certificate readiness or runtime guards.
# 70 seconds covers more than two of the ~32-second R2 jump intervals.
HOST_CLOCK_PREFLIGHT_NS=70_000_000_000

def host_clock_step(initial,previous,now):
    gap=now['monotonic_ns']-previous['monotonic_ns']
    consistent=clock_consistent(previous,now) and clock_consistent(initial,now)
    gap_ok=0 <= gap <= CLOCK_MAX_SAMPLE_GAP_NS
    ready=consistent and gap_ok and now['monotonic_ns']-initial['monotonic_ns']>=HOST_CLOCK_PREFLIGHT_NS
    return consistent,gap_ok,ready

def host_clock_preflight():
    initial=clock_sample();previous=initial;samples=[]
    print('Host clock preflight: require 70s continuous stability before disposable SDK work',flush=True)
    while True:
        now=clock_sample();consistent,gap_ok,ready=host_clock_step(initial,previous,now)
        samples.append({**now,'drift_from_previous_ns':clock_drift(previous,now),'drift_from_initial_ns':clock_drift(initial,now),'consistent':consistent,'sample_gap_ok':gap_ok})
        status='READY' if ready else 'UNSTABLE' if not (consistent and gap_ok) else 'SAMPLING'
        write('host-clock-preflight.json',{'initial':initial,'required_stable_ns':HOST_CLOCK_PREFLIGHT_NS,'jump_limit_ns':CLOCK_JUMP_NS,'max_sample_gap_ns':CLOCK_MAX_SAMPLE_GAP_NS,'status':status,'samples':samples})
        need(consistent and gap_ok,'host clock preflight failed; repair host/WSL timekeeping before rerunning; no SDK executed')
        if ready:
            print('Host clock preflight PASS',flush=True);return
        previous=now;time.sleep(0.25)

def parse_cert_dates(raw):
    lines=raw.decode('ascii').splitlines()
    need(len(lines)==2 and lines[0].startswith('notBefore=') and lines[1].startswith('notAfter='),'unexpected certificate date output')
    def parse(line):
        d=datetime.datetime.strptime(line.split('=',1)[1],'%b %d %H:%M:%S %Y GMT').replace(tzinfo=datetime.timezone.utc)
        return int(d.timestamp())*1_000_000_000
    a,b=map(parse,lines);need(a<b,'invalid certificate validity interval');return a,b


COMBINED_PROBE = r"""'use strict';
const assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path'),https=require('node:https'),crypto=require('node:crypto'),tlsmod=require('node:tls');
const {Readable}=require('node:stream');
const {pipeline}=require('node:stream/promises');
const LIMIT=4096, payload=Buffer.from(Array.from({length:257},(_,i)=>(i*31+17)&255));
const hash=b=>crypto.createHash('sha256').update(b).digest('hex');
const failure=code=>Object.assign(new Error(code),{code});
const [kind,mode,tls]=process.argv.slice(2);
function deferred(){let resolve;const promise=new Promise(ok=>{resolve=ok;});return {promise,resolve};}
async function bounded(p,label){let t;try{return await Promise.race([p,new Promise((_,bad)=>{t=setTimeout(()=>bad(failure('FIXTURE_WAIT_'+label)),8000);})]);}finally{clearTimeout(t);}}
// One reader and dispatcher per response. Ownership transfers at headers and ends
// on EOF, read failure or Node stream destruction, not at sendRequest return.
function liveBridge(body,dispatcher,c){
 assert(body);const reader=body.getReader(),done=deferred();let pending=null,ended=false,cleanup=null;
 const h=crypto.createHash('sha256');c.responseBytes=0;c.cleanup=null;c.complete=false;c.readError=null;c.responseHash=null;c.cleanupError=null;
 function finish(ok){if(!cleanup){c.cleanup=ok?'close':'destroy';cleanup=(async()=>{
  try{if(!ok){const a=dispatcher.destroy();const b=reader.cancel();await Promise.allSettled([b]);await a;}else await dispatcher.close();}
  catch(e){c.cleanupError={name:e?.name??null,code:e?.code??null};throw e;}
  finally{if(pending)await pending.catch(()=>{});reader.releaseLock();c.complete=true;done.resolve();}
 })();}return cleanup;}
 const stream=new Readable({highWaterMark:1,read(){
  if(pending||ended||this.destroyed)return;
  pending=reader.read();pending.then(x=>{pending=null;if(this.destroyed)return;
   if(x.done){ended=true;c.responseHash=h.digest('hex');finish(true).then(()=>this.push(null),e=>this.destroy(e));return;}
   const b=Buffer.from(x.value);c.responseBytes+=b.length;
   if(c.responseBytes>LIMIT){this.destroy(failure('FIXTURE_RESPONSE_LIMIT'));return;}
   h.update(b);this.push(b);
  },e=>{pending=null;c.readError={name:e?.name??null,code:e?.code??null};if(!this.destroyed)this.destroy(e);});
 },destroy(err,cb){finish(ended).then(()=>cb(err),e=>cb(err||e));}});
 return {stream,done:done.promise};
}
async function consume(stream,first){const parts=[];for await(const chunk of stream){parts.push(Buffer.from(chunk));if(parts.length===1&&first)await first();}return Buffer.concat(parts);}
async function control(mode){
 let cancels=0,closes=0,destroys=0;const c={};let ctrl;
 const web=new ReadableStream({start(x){ctrl=x;x.enqueue(payload.subarray(0,123));},cancel(){cancels++;}});
 const bridge=liveBridge(web,{async close(){closes++;},async destroy(){destroys++;}},c);
 if(mode==='complete'){const received=await consume(bridge.stream,()=>{assert.equal(c.complete,false);ctrl.enqueue(payload.subarray(123));ctrl.close();});assert.deepEqual(received,payload);}
 else if(mode==='destroy'){for await(const x of bridge.stream){assert.deepEqual(x,payload.subarray(0,123));break;}}
 else if(mode==='error'){await assert.rejects(consume(bridge.stream,()=>ctrl.error(failure('FIXTURE_CONTROL_ERROR'))),{code:'FIXTURE_CONTROL_ERROR'});}
 else throw Error('unknown control');
 await bounded(bridge.done,'CONTROL_CLEANUP');assert(c.complete);assert.equal(c.cleanupError,null);assert.equal(closes,mode==='complete'?1:0);assert.equal(destroys,mode==='complete'?0:1);assert.equal(cancels,mode==='destroy'?1:0);assert.equal(web.locked,false);
 return {classification:'control-pass',mode,c,cancels,closes,destroys};
}
async function sdk(mode){
 assert(['empty-upload','empty-download'].includes(mode));
 const envKeys=['NODE_TLS_REJECT_UNAUTHORIZED','NODE_EXTRA_CA_CERTS','NODE_OPTIONS','SSL_CERT_FILE','SSL_CERT_DIR','HTTP_PROXY','HTTPS_PROXY','ALL_PROXY','NO_PROXY','http_proxy','https_proxy','all_proxy','no_proxy','NODE_USE_ENV_PROXY'];
 for(const key of envKeys)assert.equal(process.env[key],undefined,key);
 const read=n=>fs.readFileSync(path.join(tls,n)),ca=read('ca.pem'),cert=read('server.pem');
 const {ShareServiceClient,StorageSharedKeyCredential,newPipeline}=require('@azure/storage-file-share');
 const {fetch,Agent}=require('undici');
 const version=n=>JSON.parse(fs.readFileSync(path.join(__dirname,'node_modules',n,'package.json'),'utf8')).version;
 assert.equal(version('@azure/storage-file-share'),'12.33.0');assert.equal(version('undici'),'8.14.1');
 assert.equal(fs.realpathSync(require.resolve('undici')),fs.realpathSync(path.join(__dirname,'node_modules/undici/index.js')));
 const empty=Buffer.alloc(0),account='fixtureaccount',filePath='/fixtureaccount/fixture-share/fixture-file';
 const calls=[],wire=[],sockets=new Set(),handlers=new Set(),dispatchers=new Set(),bridges=[],faults=[];
 let entity=mode==='empty-upload'?null:empty,origin,recovering=false,serverFailure=false;
 const common={'etag':'"fixture"','last-modified':'Sat, 12 Dec 2026 10:00:00 GMT','x-ms-request-id':'fixture','x-ms-version':'2022-11-02'};
 const server=https.createServer({key:read('server.key'),cert},(req,res)=>{
  const task=(async()=>{
   try{
    const chunks=[];let total=0;for await(const chunk of req){total+=chunk.length;assert(total<=LIMIT);chunks.push(chunk);}const body=Buffer.concat(chunks);
    const u=new URL(req.url,'https://127.0.0.1'),row={method:req.method,path:u.pathname,comp:u.searchParams.get('comp'),range:req.headers['x-ms-range']??req.headers.range??null,declaredFileLength:req.headers['x-ms-content-length']??null,fileType:req.headers['x-ms-type']??null,requestBytes:body.length,requestHash:hash(body),sharedKey:(req.headers.authorization||'').startsWith('SharedKey '+account+':'),proxyAuth:req.headers['proxy-authorization']!==undefined,status:null,responseBytes:0,finish:false,closed:false,recovery:recovering};wire.push(row);
    res.on('finish',()=>{row.finish=true;});res.on('close',()=>{row.closed=true;});
    assert.equal(u.pathname,filePath);assert(row.sharedKey&&!row.proxyAuth);assert.equal(body.length,0);assert.equal(row.comp,null);
    if(req.method==='PUT'){
     assert.equal(mode,'empty-upload');assert.equal(entity,null);assert.equal(row.range,null);assert.equal(row.fileType,'file');assert.equal(row.declaredFileLength,'0');assert.equal(wire.length,1);
     entity=empty;row.status=201;res.writeHead(201,{...common,'content-length':'0'});res.end();return;
    }
    assert.equal(req.method,'GET');assert(entity!==null);
    if(recovering){assert.equal(row.range,'bytes=19-218');const data=payload.subarray(19,219);row.status=206;row.responseBytes=data.length;res.writeHead(206,{...common,'content-type':'application/octet-stream','content-length':String(data.length),'content-range':'bytes 19-218/257','x-ms-type':'File'});res.end(data);return;}
    assert.equal(row.range,null);assert.equal(entity.length,0);row.status=200;
    res.writeHead(200,{...common,'content-type':'application/octet-stream','content-length':'0','x-ms-type':'File'});res.end();
   }catch(e){serverFailure=true;faults.push(String(e?.message??e).slice(0,300));if(!res.headersSent)res.writeHead(500);res.end();}
  })();handlers.add(task);task.finally(()=>handlers.delete(task));
 });
 server.on('connection',socket=>{sockets.add(socket);socket.on('error',()=>{});socket.on('close',()=>sockets.delete(socket));});
 await new Promise((ok,bad)=>{server.once('error',bad);server.listen(0,'127.0.0.1',ok);});origin='https://127.0.0.1:'+server.address().port;
 function responseHeaders(requestHeaders,values){const copy=requestHeaders.clone();for(const n of copy.headerNames())copy.remove(n);assert.deepEqual(copy.toJson(),{});for(const [k,v] of Object.entries(values))copy.set(k,v);assert.deepEqual(copy.toJson(),values);return copy;}
 const httpClient={async sendRequest(request){
  const u=new URL(request.url),headerMap=request.headers.toJson({preserveCase:true}),normalized=Object.fromEntries(Object.entries(headerMap).map(([k,v])=>[k.toLowerCase(),v]));
  const c={method:request.method,path:u.pathname,comp:u.searchParams.get('comp'),range:normalized['x-ms-range']??normalized.range??null,declaredFileLength:normalized['x-ms-content-length']??null,sharedKey:(normalized.authorization||'').startsWith('SharedKey '+account+':'),proxyAuth:normalized['proxy-authorization']!==undefined,bodyKind:request.body==null?'none':Buffer.isBuffer(request.body)?'Buffer':request.body instanceof Uint8Array?'Uint8Array':typeof request.body,verifiedOrigin:0,status:null,cleanup:null,complete:false,cleanupError:null,error:null,fetchBodyPresent:null,returnedStream:false,recovery:recovering};calls.push(c);
  assert.equal(u.origin,origin);assert(!u.username&&!u.password&&!u.hash);assert.equal(u.pathname,filePath);assert(['PUT','GET'].includes(c.method));assert.equal(c.comp,null);assert(c.sharedKey&&!c.proxyAuth);
  assert(request.body==null||((Buffer.isBuffer(request.body)||request.body instanceof Uint8Array||typeof request.body==='string')&&request.body.length===0));assert.equal(Number(normalized['content-length']??0),0);
  const dispatcher=new Agent({connect:{ca,rejectUnauthorized:true,checkServerIdentity:(host,peer)=>{const err=tlsmod.checkServerIdentity(u.hostname,peer);if(!err)c.verifiedOrigin++;return err;}}});assert(!dispatchers.has(dispatcher));dispatchers.add(dispatcher);
  let transferred=false,success=false;const timeout=AbortSignal.timeout(6000);
  try{
   const signal=request.abortSignal&&typeof request.abortSignal.addEventListener==='function'?AbortSignal.any([request.abortSignal,timeout]):timeout;
   const r=await fetch(u,{method:c.method,headers:headerMap,dispatcher,redirect:'manual',signal});c.status=r.status;c.fetchBodyPresent=r.body!==null;
   assert.equal(r.status,c.method==='PUT'?201:recovering?206:200);
   const headers=responseHeaders(request.headers,Object.fromEntries(r.headers));assert.deepEqual(request.headers.toJson({preserveCase:true}),headerMap);
   const result={request,status:r.status,headers};
   if(c.method==='GET'){
    if(r.body){const bridge=liveBridge(r.body,dispatcher,c);bridges.push(bridge);transferred=true;result.readableStreamBody=bridge.stream;}
    else{assert.equal(r.headers.get('content-length'),'0');assert(!recovering);c.responseBytes=0;c.responseHash=hash(empty);result.readableStreamBody=Readable.from([]);}
    c.returnedStream=true;
   }else{
    if(r.body){const reader=r.body.getReader();try{const item=await reader.read();assert(item.done&&!item.value);}finally{reader.releaseLock();}}
    c.responseBytes=0;c.responseHash=hash(empty);result.bodyAsText='';
   }
   success=true;return result;
  }catch(e){c.error={name:e?.name??null,code:e?.code??null};throw e;}
  finally{if(!transferred){c.cleanup=success?'close':'destroy';try{if(success)await dispatcher.close();else await dispatcher.destroy();}catch(e){c.cleanupError={name:e?.name??null,code:e?.code??null};throw e;}finally{c.complete=true;}}}
 }};
 const client=new ShareServiceClient(origin+'/'+account,newPipeline(new StorageSharedKeyCredential(account,Buffer.alloc(32,7).toString('base64')),{retryOptions:{maxTries:1},httpClient})).getShareClient('fixture-share').rootDirectoryClient.getFileClient('fixture-file');
 const source=path.join(tls,'empty-source-'+mode),destination=path.join(tls,'empty-destination-'+mode);
 const uploadProgress=[],downloadProgress=[];let destinationClosed=false;
 try{
  if(mode==='empty-upload'){
   fs.writeFileSync(source,empty,{flag:'wx',mode:0o600});const identity=fs.statSync(source);assert(identity.isFile()&&identity.size===0);
   await bounded(client.uploadFile(source,{rangeSize:100,concurrency:2,onProgress:e=>uploadProgress.push(e.loadedBytes)}),'EMPTY_UPLOAD');
   assert.equal(wire.length,1);assert.equal(calls.length,1);assert.equal(entity.length,0);assert.deepEqual(uploadProgress,[]);
   assert.equal(fs.statSync(source).size,0);assert.equal(fs.statSync(source).ino,identity.ino);
  }
  fs.writeFileSync(destination,Buffer.from('stale destination bytes'),{flag:'wx',mode:0o600});
  const response=await bounded(client.download(0,undefined,{maxRetryRequests:1,onProgress:e=>downloadProgress.push(e.loadedBytes)}),'EMPTY_HEADERS');
  assert.equal(response.contentLength,0);assert(response.readableStreamBody&&typeof response.readableStreamBody.pipe==='function');
  const sink=fs.createWriteStream(destination,{flags:'w',mode:0o600});sink.once('close',()=>{destinationClosed=true;});
  await bounded(pipeline(response.readableStreamBody,sink),'EMPTY_DESTINATION');
  assert(destinationClosed&&sink.closed&&sink.writableFinished);const stored=fs.readFileSync(destination);assert.deepEqual(stored,empty);assert.deepEqual(downloadProgress,[]);
  for(const bridge of bridges)await bounded(bridge.done,'EMPTY_BRIDGE_CLEANUP');
  const expectedMethods=mode==='empty-upload'?['PUT','GET']:['GET'];assert.deepEqual(calls.map(c=>c.method),expectedMethods);assert.deepEqual(wire.map(w=>w.method),expectedMethods);
  for(const c of calls){assert(c.complete&&c.cleanup==='close'&&c.cleanupError===null&&c.verifiedOrigin>0&&c.sharedKey&&!c.proxyAuth);assert.equal(c.responseBytes,0);assert.equal(c.responseHash,hash(empty));}
  assert.equal(calls.at(-1).returnedStream,true);assert.equal(calls.at(-1).status,200);
  recovering=true;const recovery=await bounded(client.download(19,200,{maxRetryRequests:0}),'RECOVERY_HEADERS');const recovered=await bounded(consume(recovery.readableStreamBody),'RECOVERY_BODY');
  for(const bridge of bridges)await bounded(bridge.done,'RECOVERY_BRIDGE_CLEANUP');
  assert.deepEqual(recovered,payload.subarray(19,219));assert.equal(calls.length,expectedMethods.length+1);assert.equal(wire.length,calls.length);assert.equal(dispatchers.size,calls.length);
  const c=calls.at(-1);assert(c.complete&&c.cleanup==='close'&&c.cleanupError===null&&c.verifiedOrigin>0&&c.returnedStream);assert.equal(c.responseBytes,200);assert.equal(c.responseHash,hash(recovered));
  await bounded(Promise.all([...handlers]),'HANDLERS');assert.equal(serverFailure,false,JSON.stringify(faults));assert(wire.every(w=>w.finish&&w.sharedKey&&!w.proxyAuth));
  return {classification:'native-observed',mode,versions:{azure:version('@azure/storage-file-share'),undici:version('undici')},sourceBytes:mode==='empty-upload'?0:null,uploadProgress,downloadProgress,destinationBytes:stored.length,destinationHash:hash(stored),destinationClosed,expectedEmptyHash:hash(empty),recoveryHash:hash(recovered),expectedRecoveryHash:hash(payload.subarray(19,219)),calls,wire};
 }finally{for(const bridge of bridges)bridge.stream.destroy();for(const socket of sockets)socket.destroy();await new Promise(ok=>server.close(ok));await bounded(Promise.all(bridges.map(b=>b.done)),'FINAL_CLEANUP');}
}
(async()=>{assert(['control','sdk'].includes(kind));console.log(JSON.stringify(kind==='control'?await control(mode):await sdk(mode)));})().catch(e=>{console.error(JSON.stringify({name:e?.name??'Error',code:e?.code??null,stack:String(e?.stack??'').split('\n').slice(1,5).map(x=>x.replaceAll(__dirname,'[copy]'))}));process.exitCode=1;});
"""

def run_probes():
    need(sys.platform=='linux' and platform.machine()=='x86_64','expected Linux x86_64')
    node,cli=toolchain();troot=cli.parent.parent
    accepted=checked_dir(root,c2a1_pin[0]);orig=checked_dir(accepted,'scratch/official')
    pinned=safe(accepted,'workspace-inventory.json').read_bytes();need(sha(pinned)=='eb46bb143fa21abf671c976525fac429357059c05cf5c5319a8002517e9a978d','official inventory pin mismatch')
    official=json_strict(pinned);write('official-original-before.json',stage_inventory(orig));need(json_strict(safe(run,'official-original-before.json').read_bytes())==official,'official tree changed')
    install=checked_dir(root,c2b2b1_pin[0]);source=checked_dir(install,'scratch/five-direct');pin=safe(install,'workspace-inventory.json').read_bytes()
    need(sha(pin)=='b295344ba32d7331840bca1cd257d93a3ba9472d5fa7139f3399edf4ba2bddac' and pin==safe(install,'workspace-final-inventory.json').read_bytes(),'five-direct inventory pin mismatch')
    expected=json_strict(pin); before=stage_inventory(source);write('five-direct-original-before.json',before);need(len(before)==21817 and before==expected,'five-direct tree changed')
    tool_before=stage_inventory(troot);write('npm-tree-before.json',tool_before)
    try:
        scratch=run/'scratch';scratch.mkdir();home=scratch/'home';home.mkdir();tmp=scratch/'tmp';tmp.mkdir();work=scratch/'five-direct';shutil.copytree(source,work,symlinks=True,copy_function=shutil.copy2)
        copied=stage_inventory(work);write('copy-before.json',copied);need(copied==expected,'copy mismatch')
        env={'HOME':str(home),'PATH':str(node.parent)+':/usr/sbin:/usr/bin:/sbin:/bin','TMPDIR':str(tmp),'LANG':'C.UTF-8','LC_ALL':'C.UTF-8','GIT_CONFIG_NOSYSTEM':'1','GIT_CONFIG_GLOBAL':'/dev/null','GIT_TERMINAL_PROMPT':'0'};write('probe-environment.json',env)
        wrapper=run/'namespace.sh';wrapper.write_text(NAMESPACE,encoding='utf-8')
        name='azure-empty-file.cjs'; need(not (work/name).exists(),'probe exists'); (work/name).write_text(COMBINED_PROBE,encoding='utf-8'); (run/name).write_text(COMBINED_PROBE,encoding='utf-8')
        tls=scratch/'tls'; tls.mkdir()
        # Isolated short-lived synthetic root/leaf certificates; never archive private keys.
        openssl=shutil.which('openssl',path=env['PATH']); need(openssl is not None,'openssl unavailable')
        certenv={**env,'OPENSSL_CONF':'/dev/null'}
        cert_receipts=[]
        def sslcmd(label,args,ok=True):
            cmd=[openssl,*map(str,args)]
            result=subprocess.run(cmd,env=certenv,cwd=tls,capture_output=True,timeout=30)
            (run/('cert-'+label+'.stdout')).write_bytes(result.stdout)
            (run/('cert-'+label+'.stderr')).write_bytes(result.stderr)
            row={'label':label,'argv':cmd,'exit':result.returncode,'expected_success':ok,'stdout_sha256':sha(result.stdout),'stderr_sha256':sha(result.stderr)}
            cert_receipts.append(row);write('cert-commands.json',cert_receipts)
            need((result.returncode==0)==ok,'unexpected certificate command outcome '+label)
            return result.stdout
        sslcmd('version',['version'])
        sslcmd('ca',['req','-x509','-newkey','rsa:2048','-sha256','-nodes','-days','2','-subj','/CN=PR26 synthetic TLS CA','-addext','basicConstraints=critical,CA:TRUE','-addext','keyUsage=critical,keyCertSign,cRLSign','-keyout',tls/'ca.key','-out',tls/'ca.pem'])
        ext=tls/'server.ext'; ext.write_text('[leaf]\nbasicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature,keyEncipherment\nextendedKeyUsage=serverAuth\nsubjectAltName=IP:127.0.0.1\n',encoding='utf-8');shutil.copyfile(ext,run/'server.ext')
        sslcmd('server-csr',['req','-new','-newkey','rsa:2048','-sha256','-nodes','-subj','/CN=PR26 synthetic server','-keyout',tls/'server.key','-out',tls/'server.csr'])
        sslcmd('server-sign',['x509','-req','-in',tls/'server.csr','-CA',tls/'ca.pem','-CAkey',tls/'ca.key','-set_serial','11','-days','2','-sha256','-extfile',ext,'-extensions','leaf','-out',tls/'server.pem'])
        for prefix in ['ca','server']:
            pem=tls/(prefix+'.pem'); need(regular(pem) and b'PRIVATE KEY' not in pem.read_bytes(),'missing or unsafe certificate material');shutil.copyfile(pem,run/(prefix+'.pem'))
        write('cert-toolchain.json',{'openssl_sha256':digest(Path(openssl).resolve()),'public_certificates':{prefix:digest(tls/(prefix+'.pem')) for prefix in ['ca','server']}})
        # No certificate backdating, time override, or trust bypass. Wait a bounded
        # monotonic interval for both fresh certificates to have a validity margin.
        dates={prefix:parse_cert_dates(sslcmd(prefix+'-dates',['x509','-in',tls/(prefix+'.pem'),'-noout','-dates'])) for prefix in ['ca','server']}
        not_before=max(x[0] for x in dates.values()); not_after=min(x[1] for x in dates.values())
        need(not_after-not_before>2*CLOCK_MARGIN_NS,'certificate validity interval too short')
        initial=clock_sample(); previous=initial; stable=None; samples=[]; ready=None
        while True:
            now=clock_sample(); stable,ready,consistent,valid,gap_ok=readiness_step(previous,stable,now,not_before,not_after)
            elapsed=now['monotonic_ns']-initial['monotonic_ns']
            if elapsed>=CLOCK_WAIT_NS: ready=None
            samples.append({**now,'drift_from_previous_ns':clock_drift(previous,now),'consistent':consistent,'valid_margin':valid,'sample_gap_ok':gap_ok,'stable_start':stable})
            write('certificate-clock-readiness.json',{'cert_dates_ns':dates,'margin_ns':CLOCK_MARGIN_NS,'stable_ns':CLOCK_STABLE_NS,'jump_limit_ns':CLOCK_JUMP_NS,'wait_limit_ns':CLOCK_WAIT_NS,'max_sample_gap_ns':CLOCK_MAX_SAMPLE_GAP_NS,'samples':samples,'ready':ready})
            if ready is not None: break
            need(elapsed<CLOCK_WAIT_NS,'certificate validity/stable clock readiness timeout; check host/WSL clock synchronization before rerun')
            previous=now;time.sleep(0.25)
        clock_last=ready
        def clock_guard(label):
            nonlocal clock_last
            current=clock_sample(); consistent=clock_consistent(clock_last,current) and clock_consistent(ready,current)
            valid=clock_valid(current,not_before,not_after)
            write('clock-'+label+'.json',{'sample':current,'previous':clock_last,'ready':ready,'drift_ns':clock_drift(clock_last,current),'drift_from_ready_ns':clock_drift(ready,current),'consistent':consistent,'valid_margin':valid})
            need(consistent and valid,'certificate clock guard failed '+label)
            clock_last=current
            return current
        clock_guard('before-cert-verify')
        sslcmd('server-ip',['verify','-CAfile',tls/'ca.pem','-purpose','sslserver','-verify_ip','127.0.0.1',tls/'server.pem'])
        sslcmd('server-wrong-ip',['verify','-CAfile',tls/'ca.pem','-purpose','sslserver','-verify_ip','127.0.0.2',tls/'server.pem'],False)
        clock_guard('after-cert-verify')
        sourcepaths=['node_modules/@azure/storage-file-share/package.json', 'node_modules/@azure/storage-file-share/dist/commonjs/Clients.js', 'node_modules/@azure/storage-file-share/dist/commonjs/Clients.d.ts', 'node_modules/@azure/storage-file-share/dist/commonjs/Pipeline.js', 'node_modules/@azure/storage-file-share/dist/commonjs/FileDownloadResponse.js', 'node_modules/@azure/storage-file-share/dist/commonjs/utils/RetriableReadableStream.js', 'node_modules/@azure/storage-file-share/dist/commonjs/generated/api/file/operations.js', 'node_modules/@azure/storage-file-share/dist/commonjs/generated/static-helpers/serialization/get-binary-stream-response.js', 'node_modules/@azure/storage-file-share/dist/commonjs/generated/static-helpers/storageCompatResponse.js', 'node_modules/@azure/core-http-compat/dist/commonjs/httpClientAdapter.js', 'node_modules/@azure/core-http-compat/dist/commonjs/response.js', 'node_modules/@azure/core-rest-pipeline/dist/commonjs/interfaces.d.ts', 'node_modules/@typespec/ts-http-runtime/dist/commonjs/nodeHttpClient.js', 'node_modules/undici/package.json', 'node_modules/undici/index.js', 'node_modules/@azure/storage-file-share/dist/commonjs/utils/utils.common.js']
        for i,p in enumerate(sourcepaths):
            raw=safe(work,p).read_bytes();need(sha(raw)==expected[p]['sha256'],'source pin mismatch');(run/('source-'+str(i)+'.js')).write_bytes(raw)
        write('source-identities.json',[{'path':p,'sha256':expected[p]['sha256'],'archive':'source-'+str(i)+'.js'} for i,p in enumerate(sourcepaths)])
        receipts=[]
        def command(label,argv,timeout=120):
            clock_guard(label+'-before')
            out=run/(label+'.stdout');err=run/(label+'.stderr');net=run/(label+'-namespace.json');cmd=['unshare','--user','--map-root-user','--net','--pid','--fork','--mount-proc','--kill-child','--','bash',str(wrapper),str(net),*map(str,argv)];start=time.monotonic_ns()
            with out.open('xb') as o,err.open('xb') as e:
                with subprocess.Popen(cmd,cwd=work,env=env,stdout=o,stderr=e,start_new_session=True) as proc:
                    try: code=proc.wait(timeout=timeout)
                    except subprocess.TimeoutExpired:
                        try:os.killpg(proc.pid,signal.SIGKILL)
                        except ProcessLookupError:pass
                        proc.wait();code=124
            rec={'argv':cmd,'exit':code,'elapsed_monotonic_ns':time.monotonic_ns()-start,'stdout_sha256':digest(out),'stderr_sha256':digest(err)};write(label+'-exit.json',rec);receipts.append({'name':label,**rec});write('command-receipts.json',receipts);print(label,'exit',code,flush=True)
            clock_guard(label+'-after')
            b=json_strict(safe(run,net.name).read_bytes());need([x['ifname'] for x in b['before']['links']]==['lo'] and not b['before']['routes4'] and not b['before']['routes6'],'namespace before mismatch');a=b['after'];need([x['ifname'] for x in a['links']]==['lo'] and 'UP' in a['links'][0]['flags'] and all(x.get('dev')=='lo' and x.get('dst') in ('127.0.0.0/8','127.0.0.1','127.0.0.1/32','::1','::1/128') for x in a['routes4']+a['routes6']),'namespace after mismatch')
            return code,out.read_bytes(),err.read_bytes()
        c,o,e=command('node-version',[node,'--version']);need(c==0 and o.strip()==b'v24.23.0' and not e,'Node version mismatch')
        results=[]
        for kind,modes in [('control',['complete','destroy','error']),('sdk',['empty-upload','empty-download'])]:
            for mode in modes:
                c,o,e=command(kind+'-'+mode,[node,work/name,kind,mode,tls],timeout=45)
                ob=json_strict(o) if c==0 else None
                results.append({'id':kind+'-'+mode,'exit':c,'stderr_empty':not e,'observation':ob});write('observations.json',results)
        classes=collections.Counter(r['observation']['classification'] if r['observation'] else 'probe-failure' for r in results)
        summary={'status':'COLLECTED_NOT_ACCEPTED','classification':'azure-empty-file-applicability-feasibility','observations':results,'classifications':dict(classes),'limits':['Two actual SDK observations: uploadFile of an empty disposable file (one zero-size create PUT, no range PUT, no progress) with empty readback; public full-file download of an existing empty fixture into a disposable pre-existing nonempty file using an explicit pipeline, exact zero-byte output and clean dispatcher ownership. Both include exact nonempty same-client recovery. Three repeated independent bridge controls excluded. No downloadToFile, real Azure, NNI wrapper, production overwrite policy or ETag remediation acceptance.']};write('probe-summary.json',summary)
        need(all(r['exit']==0 and r['stderr_empty'] and r['observation'] is not None for r in results),'probe process failure or stderr')
        need(classes=={'control-pass':3,'native-observed':2},'unexpected probe classification')
        return summary
    finally:
        if 'work' in locals() and work.is_dir():
            final=stage_inventory(work);write('copy-after.json',final);delta=graph_delta(expected,final);write('copy-delta.json',delta)
        after=stage_inventory(source);write('five-direct-original-after.json',after);need(after==expected,'five-direct original changed')
        after=stage_inventory(orig);write('official-original-after.json',after);need(after==official,'official original changed')
        after=stage_inventory(troot);write('npm-tree-after.json',after);need(after==tool_before,'toolchain changed');toolchain()
        if 'delta' in locals():
            need(not delta['changed'] and not delta['removed'],'disposable original entries changed')
            need(set(delta['added'])=={'azure-empty-file.cjs'} and delta['added']['azure-empty-file.cjs']['sha256']==sha(COMBINED_PROBE.encode()),'unexpected disposable additions')

before=state(); write('repo-before.json',before)
prior=evidence('before'); d6b,stage_entries=stage_evidence('before')
print('Preflight: exact source, PR26 29802 collection/runtime and 43 maintenance artifact hashes, PR25 96 original manifests + 3 copies, D.6b 419 artifact hashes PASS',flush=True)
stage=checked_dir(d6b,'homes/runtime/nni_node')
physical=stage_inventory(stage); write('stage-before.json',physical)
need(len(physical)==6316 and physical==json_strict(safe(root/sdk_pin[0],'stage-before.json').read_bytes()),'original stage differs from accepted A.2 inventory')
try:
    settling=settling_observation()
    confirmation=collect_clock_diagnostics()
    confirmation['settling']=settling
    write('clock-diagnostic-summary.json',confirmation)
    need(confirmation['postchange_disposition']=='STABLE_IN_SAMPLE','fresh dual-clock confirmation unstable or incomplete; no SDK executed')
    linux_window=confirmation['linux_utc_window_ns']; windows_window=confirmation['windows']['utc_window_ns']
    need(max(linux_window[0],windows_window[0])<min(linux_window[1],windows_window[1]),'host/guest confirmation windows do not overlap')
    host_clock_preflight()
    summary=run_probes()
    write('sdk-clock-final-status.json',linux_status())
    need(service_off(json_strict(safe(run,'sdk-clock-final-status.json').read_bytes())),'controlled service-off state lost at end of SDK probes')
finally:
    afterphysical=stage_inventory(stage); write('stage-after.json',afterphysical)
    after=state(); write('repo-after.json',after); later=evidence('after'); d6b_after,entries_after=stage_evidence('after')
    need(physical==afterphysical and before==after and prior==later and stage_entries==entries_after and d6b==d6b_after,'repository, stage, historical evidence or prior ZIP availability changed')
    print('Final source, stage and evidence comparison PASS',flush=True)
write('summary.json',summary); print(json.dumps(summary,indent=2))

PY
statuses=("${PIPESTATUS[@]}")
set -e
printf 'controller\t%s\ntee\t%s\n' "${statuses[0]}" "${statuses[1]}" > "$run/test-exits.tsv"
python3 -I -B - "$run" <<'PY'
import hashlib,sys,zipfile
from pathlib import Path
r=Path(sys.argv[1]); m=r/'runtime-evidence.sha256'; z=r.with_suffix('.zip'); assert not m.exists() and not z.exists() and not z.is_symlink()
files={}
for p in sorted(r.rglob('*')):
    if p.is_relative_to(r/'scratch'): continue
    assert not p.is_symlink(),p
    if p.is_file(): files[p.relative_to(r).as_posix()]=p
    else: assert p.is_dir(),p
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
with m.open('x',encoding='utf-8',newline='\n') as f:
    for n,p in files.items(): f.write(f'{sha(p)}  {n}\n')
files[m.name]=m
with zipfile.ZipFile(z,'x',compression=zipfile.ZIP_DEFLATED) as a:
    for n,p in files.items(): a.write(p,n)
with zipfile.ZipFile(z) as a:
    assert len(a.namelist())==len(files) and set(a.namelist())==set(files) and a.testzip() is None
    for n,p in files.items(): assert hashlib.sha256(a.read(n)).hexdigest()==sha(p),n
print(f'Manifest SHA-256: {sha(m)}\nZIP: {z} ({len(files)} members)\nZIP SHA-256: {sha(z)}')
PY
printf 'Evidence directory: %s\n' "$run"
if (( statuses[0] != 0 || statuses[1] != 0 )); then
    printf 'C.2b.2b.4c.3d.4 Azure empty-file applicability FAILED; retained partial ZIP.\n' >&2; exit 1
fi
printf 'C.2b.2b.4c.3d.4 Azure empty-file applicability COMPLETE; independent review pending.\n'
