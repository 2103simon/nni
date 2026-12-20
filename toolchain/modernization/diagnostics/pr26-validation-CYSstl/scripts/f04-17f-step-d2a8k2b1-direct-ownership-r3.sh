#!/usr/bin/env bash
# F04-17f D.2a.8k.2b.1: direct TLS connector ownership remediation.
set -euo pipefail
umask 077
root="$HOME/code/nni-build/toolchain/modernization/diagnostics/pr26-validation-CYSstl"
repo="$HOME/code/nni"
script="$root/scripts/f04-17f-step-d2a8k2b1-direct-ownership-r3.sh"
test -d "$root" && test ! -L "$root"
test -f "$script" && test ! -L "$script"
test "$(realpath -- "$0")" = "$script"
run=$(mktemp -d "$root/step-d2a8k2b1-direct-ownership-r3-XXXXXX")
printf 'Evidence directory: %s\n' "$run"
cp -- "$script" "$run/driver.sh"
set +e
python3 -I -B - "$repo" "$root" "$run" <<'PY' 2>&1 | tee "$run/task.log"
import collections, hashlib, json, os, re, shutil, stat, subprocess, sys, zipfile
from pathlib import Path, PurePosixPath
repo, root, run = map(Path, sys.argv[1:])
base='0366684888961b4071fdf80ebf79a4cd91a7502b'
topic='d59c268995bcb0f8c824e716fe1f94b59e60ffdf'
phase_characterization_topic='3902f75f5addfaa97f3ad5d2354f5b5ca062897a'
phase_characterization_parent='2b1ad09d21a0d5514d31da0c2c6e108b70a7b22a'
proxy_mutual_docs_topic='1677fd1d9581a8bc3e15aca17e2ba9058855059a'
proxy_scoped_topic='6c6d455d816ea49017625a0815a000192c75fa89'
proxy_scoped_docs_topic='ea68faa95a5cb4c40d9b46b870384c320b2dfa3d'
owned_proxy_reconciled_topic='c16ee25ac6396a7a99b4c82da365d2cc7187b169'
proxy_mutual_topic='5387f2eda1b9832c409f26e7dee85d888f8c97f2'
connect_topic='2025b12ea93d2f5935811ea1b6b309b10cec3134'
owned_proxy_topic='0f58d40eb0c35aece6da721a973bd98cb9508168'
proxy_selection_topic='b6e7a7cc48d9e57ea6e1ae26bfa2e8d591520eba'
proxy_reconciled_topic='dde18b8803233b6a1527b484a99a1e3944ede8a1'
mutual_tls_topic='8d171d14955b0f9e6599fede069a5e08b0e0c02b'
scoped_tls_topic='6a827a39bc222d6da8fb6d266d6bb5041af1dce5'
direct_tls_topic='3454546f1cb85cc2c1130595d7bfd8aa52db0ea0'
reconciled_d2a_topic='e899815e6441efae720edc09b4341584c2db57f9'
retry_topic='dd60c8afeccad0fb3a76c530c48f6b5bc3d4572d'
owned_topic='3056c4871a47ec923463a021ae0aa8304e20cf6f'
phase_topic='09f63062f0852808a256c024f4b1ee99718d2085'
teardown_topic='ada0c4a9ad1976cb5fec4422b43a20381ec4c6b4'
owner_topic='2d61ca986fe77dda76e097e592a96e7378738ef8'
json_topic='e4697ebc55f179410d02a5003f020f1cf10fe544'
budget_topic='270d5d29dd2653fe6322c1f7e1d5c5946061fad8'
gate_topic='2405a9ea98a6bf365099753ca45601a4206421dd'
reconciled_topic='2836871dde9c5f84dc0aa47c588b5c023a050621'
policy_topic='14cd5dcfcf99f6dbb2dda596925e0245056425a8'
previous_topic='62f74954e312f58bc92575da6ca7fc07de7f33a3'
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
    dependency_paths={manager+'package.json',manager+'package-lock.json'}
    need(gs('rev-parse',policy_topic+'^')==previous_topic and gs('diff','--name-only',previous_topic,policy_topic)==manager+'package.json','policy publication scope differs')
    need(gs('merge-base',policy_topic,reconciled_topic)==policy_topic and set(gs('diff','--name-only',policy_topic,reconciled_topic).splitlines())==docs,'reconciliation changed unexpected paths')
    gate_paths={manager+'common/httpResourceGate.ts',manager+'test/common/httpResourceGate.test.ts'}
    need(gs('merge-base',reconciled_topic,gate_topic)==reconciled_topic and set(gs('diff','--name-only',reconciled_topic,gate_topic).splitlines())==gate_paths,'resource gate publication scope differs')
    need(gs('rev-parse',topic+':'+manager+'common/httpResourceGate.ts')=='9ffdd1478d567933f8290fcb593e0b9c2e777788' and gs('rev-parse',topic+':'+manager+'test/common/httpResourceGate.test.ts')=='8c2acd3c6cf674264429902b40819f88cccf1da5','published gate blob mismatch')
    budget_paths={manager+'common/httpOperationBudget.ts',manager+'test/common/httpOperationBudget.test.ts'}
    need(gs('merge-base',gate_topic,budget_topic)==gate_topic and set(gs('diff','--name-only',gate_topic,budget_topic).splitlines())==budget_paths,'operation budget publication scope differs')
    need(gs('rev-parse',topic+':'+manager+'common/httpOperationBudget.ts')=='5c311e655bb019a64825a1ca202b99b65d9529ab' and gs('rev-parse',topic+':'+manager+'test/common/httpOperationBudget.test.ts')=='cfa32794db9387989a6c258345d11e4c1342606c','published budget blob mismatch')
    json_paths={manager+'common/httpBoundedJson.ts',manager+'test/common/httpBoundedJson.test.ts'}
    need(gs('merge-base',budget_topic,json_topic)==budget_topic and set(gs('diff','--name-only',budget_topic,json_topic).splitlines())==json_paths,'bounded JSON publication scope differs')
    need(gs('rev-parse',topic+':'+manager+'common/httpBoundedJson.ts')=='5449bd27e626460b09b1481dfcedf7989a1b7a49' and gs('rev-parse',topic+':'+manager+'test/common/httpBoundedJson.test.ts')=='0f1bd70c362b5fa92f155194763bd277f55528e1','published JSON blob mismatch')
    owner_paths={manager+'common/httpResponseOwnership.ts',manager+'test/common/httpResponseOwnership.test.ts'}
    need(gs('merge-base',json_topic,owner_topic)==json_topic and set(gs('diff','--name-only',json_topic,owner_topic).splitlines())==owner_paths,'response ownership publication scope differs')
    need(gs('rev-parse',topic+':'+manager+'common/httpResponseOwnership.ts')=='112c43f29f9c46a26c06c34840954053337598a2' and gs('rev-parse',topic+':'+manager+'test/common/httpResponseOwnership.test.ts')=='f4132f77622ac75ca15fc1da68adc147c0a4c49a','published ownership blob mismatch')
    teardown_paths={manager+'common/httpBoundedTeardown.ts',manager+'test/common/httpBoundedTeardown.test.ts'}
    need(gs('merge-base',owner_topic,teardown_topic)==owner_topic and set(gs('diff','--name-only',owner_topic,teardown_topic).splitlines())==teardown_paths,'bounded teardown publication scope differs')
    need(gs('rev-parse',teardown_topic+':'+manager+'common/httpBoundedTeardown.ts')=='d2f9cd25eb05f1dccc6f9eb27c8f6e3821960f73' and gs('rev-parse',teardown_topic+':'+manager+'test/common/httpBoundedTeardown.test.ts')=='2eddb8c2d7a930c1f2a0e7ee7f6b97e19815079d','historical teardown blob mismatch')
    phase_paths={manager+'common/httpPhaseTimer.ts',manager+'test/common/httpPhaseTimer.test.ts'}
    need(gs('merge-base',teardown_topic,phase_topic)==teardown_topic and set(gs('diff','--name-only',teardown_topic,phase_topic).splitlines())==phase_paths,'phase timer publication scope differs')
    need(gs('rev-parse',topic+':'+manager+'common/httpPhaseTimer.ts')=='2bc8b482067ddf27e9a79c22bf061339ad78462b' and gs('rev-parse',topic+':'+manager+'test/common/httpPhaseTimer.test.ts')=='8ddb4cb8ae255a4373517adef257630473928fb3','published phase timer blob mismatch')
    retry_paths={manager+'common/httpRetryPolicy.ts',manager+'test/common/httpRetryPolicy.test.ts'}
    need(gs('merge-base',phase_topic,retry_topic)==phase_topic and set(gs('diff','--name-only',phase_topic,retry_topic).splitlines())==retry_paths,'retry policy publication scope differs')
    need(gs('rev-parse',topic+':'+manager+'common/httpRetryPolicy.ts')=='f010790a7ca35e4869f5f3c03b4e4a2869fc3e40' and gs('rev-parse',topic+':'+manager+'test/common/httpRetryPolicy.test.ts')=='daca9deedf526156cbdd068a7d21bbc7a7cb67e4','published retry policy blob mismatch')
    owned_paths={manager+'common/httpOwnedJsonGet.ts',manager+'test/common/httpOwnedJsonGet.test.ts'}
    need(gs('merge-base',retry_topic,owned_topic)==retry_topic and set(gs('diff','--name-only',retry_topic,owned_topic).splitlines())==owned_paths|teardown_paths,'R2 publication scope differs')
    need(gs('merge-base',owned_topic,reconciled_d2a_topic)==owned_topic and set(gs('diff','--name-only',owned_topic,reconciled_d2a_topic).splitlines())==docs,'D.2a documentation reconciliation scope differs')
    for rel,h in [('common/httpBoundedTeardown.ts','af56eedf9b08b57a5ad385aae693d8fc8c5ea49a'),('test/common/httpBoundedTeardown.test.ts','0c9721ff4b7a9cdd7f5b2d7f2b7cdf98ae910b97'),('common/httpOwnedJsonGet.ts','2d60429e1240fdd0a4f0a9836147dcc8b8190ece'),('test/common/httpOwnedJsonGet.test.ts','46d505ecd87d53e454b3d16f85c9820234100129')]:
        need(gs('rev-parse',owned_topic+':'+manager+rel)==h,'historical R2 published blob mismatch '+rel)
    for rel,h in [('modernization/build/B03.md','4760285aa8e988a420723da0bd6d87ff27cae4e1'),('ROADMAP.md','2b5298a9ca352537a9059e9a274ecc4aa643ec91'),('modernization/WP04-manager-webui.md','e2a2e8281a9c3df7abfc4b893af088ddd36bd869')]:
        need(gs('rev-parse',reconciled_d2a_topic+':'+rel)==h,'historical documentation blob mismatch '+rel)
    direct_tls_paths={manager+'common/httpDirectHttps.ts',manager+'test/common/httpDirectHttps.test.ts'}
    need(gs('merge-base',reconciled_d2a_topic,direct_tls_topic)==reconciled_d2a_topic and set(gs('diff','--name-only',reconciled_d2a_topic,direct_tls_topic).splitlines())==direct_tls_paths,'direct TLS publication scope differs')
    need(gs('rev-parse',direct_tls_topic+':'+manager+'common/httpDirectHttps.ts')=='42dde5abe9c87e4275e9e8b1850864d8ac08038e' and gs('rev-parse',direct_tls_topic+':'+manager+'test/common/httpDirectHttps.test.ts')=='2e3de7dc1ab279d6a6f841107134947eed197cbc','historical direct TLS blob mismatch')
    need(gs('merge-base',direct_tls_topic,mutual_tls_topic)==direct_tls_topic and set(gs('diff','--name-only',direct_tls_topic,mutual_tls_topic).splitlines())==direct_tls_paths,'mutual TLS publication scope differs')
    need(gs('rev-parse',mutual_tls_topic+':'+manager+'common/httpDirectHttps.ts')=='d66ee2cca7c334f9f60249e392c1fd3b0bd5a519' and gs('rev-parse',mutual_tls_topic+':'+manager+'test/common/httpDirectHttps.test.ts')=='6c2fc059bed2dab2a752c846b6d58793b46eece4','historical mutual TLS blob mismatch')
    need(gs('merge-base',mutual_tls_topic,scoped_tls_topic)==mutual_tls_topic and set(gs('diff','--name-only',mutual_tls_topic,scoped_tls_topic).splitlines())==direct_tls_paths,'scoped API TLS publication scope differs')
    need(gs('rev-parse',topic+':'+manager+'common/httpDirectHttps.ts')=='a81a396d815ccdfb43bd0033fe464bd62ca7b70e' and gs('rev-parse',topic+':'+manager+'test/common/httpDirectHttps.test.ts')=='5a7ea38cb6d0a5fa8f420138633537b059896580','published scoped API TLS blob mismatch')
    need(gs('merge-base',scoped_tls_topic,proxy_reconciled_topic)==scoped_tls_topic and set(gs('diff','--name-only',scoped_tls_topic,proxy_reconciled_topic).splitlines())==docs,'latest documentation reconciliation scope differs')
    for rel,h in [('modernization/build/B03.md','39bc9fd6c53c73604509db8028f13f26bb6d1d6e'),('ROADMAP.md','3ba25cdc139262da4922ff8b37eaecde807c266d'),('modernization/WP04-manager-webui.md','05a28d960ccf09797ed6df8826b65bba62b44307')]:
        need(gs('rev-parse',proxy_reconciled_topic+':'+rel)==h,'historical documentation blob mismatch '+rel)
    proxy_paths={manager+'common/httpProxySelection.ts',manager+'test/common/httpProxySelection.test.ts'}
    need(gs('merge-base',proxy_reconciled_topic,proxy_selection_topic)==proxy_reconciled_topic and set(gs('diff','--name-only',proxy_reconciled_topic,proxy_selection_topic).splitlines())==proxy_paths,'proxy selection publication scope differs')
    need(gs('rev-parse',topic+':'+manager+'common/httpProxySelection.ts')=='dac8af1c8e2f951faf3a4e1d43270c95bb4d37b0' and gs('rev-parse',topic+':'+manager+'test/common/httpProxySelection.test.ts')=='505167835c7d4567dc0cbeedeb3447f8f805c5cd','published proxy selection blob mismatch')
    connect_paths={manager+'common/httpProxyHttps.ts',manager+'test/common/httpProxyHttps.test.ts'}
    need(gs('merge-base',proxy_selection_topic,connect_topic)==proxy_selection_topic and set(gs('diff','--name-only',proxy_selection_topic,connect_topic).splitlines())==connect_paths,'CONNECT publication scope differs')
    need(gs('rev-parse',connect_topic+':'+manager+'common/httpProxyHttps.ts')=='f0c9f830db5525be25f68075e9404a5e742d7a6e' and gs('rev-parse',connect_topic+':'+manager+'test/common/httpProxyHttps.test.ts')=='321eec617c1adc4aae010df65b005e88de9e2fdf','historical CONNECT blob mismatch')
    owned_proxy_paths={manager+'common/httpOwnedJsonGet.ts',manager+'test/common/httpProxyHttps.test.ts'}
    need(gs('merge-base',connect_topic,owned_proxy_topic)==connect_topic and set(gs('diff','--name-only',connect_topic,owned_proxy_topic).splitlines())==owned_proxy_paths,'owned proxy publication scope differs')
    for rel,h in [('common/httpOwnedJsonGet.ts','dc7c2226a3195b6348eb5be2a986eb79677e88ee'),('test/common/httpProxyHttps.test.ts','7ddcddf2116407b2c0227bee26cb281144dc1e29'),('common/httpProxyHttps.ts','f0c9f830db5525be25f68075e9404a5e742d7a6e')]:
        need(gs('rev-parse',owned_proxy_topic+':'+manager+rel)==h,'published owned proxy blob mismatch '+rel)
    need(gs('merge-base',owned_proxy_topic,owned_proxy_reconciled_topic)==owned_proxy_topic and set(gs('diff','--name-only',owned_proxy_topic,owned_proxy_reconciled_topic).splitlines())==docs,'prior documentation scope differs')
    for rel,h in [('modernization/build/B03.md','cf5abf7b9a6331223586de1a3055ba3e7e9db6b1'),('ROADMAP.md','9d94482844fee56d6f05d7d399eded44f7de6def'),('modernization/WP04-manager-webui.md','cb39b940e55831f60d13bd844b0a6ffbfb3f6a4f')]:
        need(gs('rev-parse',owned_proxy_reconciled_topic+':'+rel)==h,'prior documentation blob mismatch '+rel)
    need(gs('rev-parse',proxy_mutual_topic+'^')==owned_proxy_reconciled_topic and set(gs('diff','--name-only',owned_proxy_reconciled_topic,proxy_mutual_topic).splitlines())==connect_paths,'mutual CONNECT publication scope differs')
    need(gs('rev-parse',proxy_mutual_docs_topic+'^')==proxy_mutual_topic and set(gs('diff','--name-only',proxy_mutual_topic,proxy_mutual_docs_topic).splitlines())==docs,'mutual CONNECT documentation scope differs')
    for rel,h in [('common/httpProxyHttps.ts','1ecdc5b972afbb3c0b913451b5c31a08dc563475'),('test/common/httpProxyHttps.test.ts','5a59708738c5976acf89fb9ded4948c5686aecdd')]:
        need(gs('rev-parse',proxy_mutual_topic+':'+manager+rel)==h,'published mutual CONNECT blob mismatch '+rel)
    for rel,h in [('ROADMAP.md','04fba2f88c96db391272aa94641cc81d6d54b3e8'),('modernization/build/B03.md','68229ce642b33a9c5303bf14f3b4d680b8dec585'),('modernization/WP04-manager-webui.md','af2999899e38fe1353220780cbac8620668cf126')]:
        need(gs('rev-parse',proxy_mutual_docs_topic+':'+rel)==h,'mutual CONNECT documentation blob mismatch '+rel)
    need(gs('rev-parse',proxy_scoped_topic+'^')==proxy_mutual_docs_topic and set(gs('diff','--name-only',proxy_mutual_docs_topic,proxy_scoped_topic).splitlines())==connect_paths,'scoped CONNECT publication scope differs')
    need(gs('rev-parse',proxy_scoped_docs_topic+'^')==proxy_scoped_topic and gs('rev-parse',phase_characterization_parent+'^')==proxy_scoped_docs_topic and set(gs('diff','--name-only',proxy_scoped_topic,proxy_scoped_docs_topic).splitlines())==docs and set(gs('diff','--name-only',proxy_scoped_docs_topic,phase_characterization_parent).splitlines())==docs,'scoped CONNECT documentation scope differs')
    for rel,h in [('common/httpProxyHttps.ts','63ac8fc4e423b743df24fb70e1efe4c57890ffb6'),('test/common/httpProxyHttps.test.ts','116ed45377a1fc38e6adf7af7942ce2f289f4ca6')]:
        need(gs('rev-parse',topic+':'+manager+rel)==h,'published scoped CONNECT blob mismatch '+rel)
    for rel,h in [('ROADMAP.md','150e94f9a3f459aafd1c4a125dbbd35b601c813a'),('modernization/build/B03.md','2153986a4165260f827b2780c53595430e348cb6'),('modernization/WP04-manager-webui.md','2f5e19154d392fec1f99d0f1e7b2464269736284')]:
        need(gs('rev-parse',phase_characterization_parent+':'+rel)==h,'scoped CONNECT documentation blob mismatch '+rel)
    need(gs('rev-parse',phase_characterization_topic+'^')==phase_characterization_parent and set(gs('diff','--name-only',phase_characterization_parent,phase_characterization_topic).splitlines())==docs,'phase characterization documentation scope differs')
    for rel,h in [('ROADMAP.md','0b9fb10ee2a6f65a67c2bd6819deb556d3708261'),('modernization/build/B03.md','4ed00d3dfdb675698e8395964ebf59019787d8f0'),('modernization/WP04-manager-webui.md','0c102985e1ac63db123b05d01d0cceda8a2d5cfd')]:
        need(gs('rev-parse',phase_characterization_topic+':'+rel)==h,'phase characterization documentation blob mismatch '+rel)
    need(gs('rev-parse',topic+'^')==phase_characterization_topic and set(gs('diff','--name-only',phase_characterization_topic,topic).splitlines())==docs,'pending TLS documentation scope differs')
    for rel,h in [('ROADMAP.md','e14e44932eb60a9853157491d4fd916adac699f6'),('modernization/build/B03.md','44d95d67ddc6e4620d4964a243880cbfd7d82bd6'),('modernization/WP04-manager-webui.md','e5a6297772c030cd453643c1f4fc075a22c58165')]:
        need(gs('rev-parse',topic+':'+rel)==h,'pending TLS documentation blob mismatch '+rel)
    need(set(gs('diff','--name-only',base,topic).splitlines())==docs|dependency_paths|gate_paths|budget_paths|json_paths|owner_paths|teardown_paths|phase_paths|retry_paths|owned_paths|direct_tls_paths|proxy_paths|connect_paths,'unexpected topic diff')
    blobs={}
    for n,h in [('package.json','3900445946e7bcdb3a1b508f2049b670c4c03376'),('package-lock.json','148532094673d1149bcaedec0d7319fd4a62a75d'),('tsconfig.json','b3d2f5fabc9956597591d25e542ef28d89a3eab7')]:
        p=manager+n; approved={'package.json':'919da41026b56e337d550e411b684a859b94166e','package-lock.json':'76befa75bf5d7d4cec78b8e384993ec226f68e08'}.get(n,h)
        need(gs('rev-parse',base+':'+p)==h and gs('rev-parse',topic+':'+p)==approved,'manifest/lock identity mismatch'); need(sha(blob(p))==digest(safe(repo,p)),'checkout bytes mismatch'); blobs[p]={'baseline':h,'topic':approved}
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

c2b2b4c3d4_pin=('step-c2b2b4c3d4-azure-empty-file-j7KodI','310988830f4446a58b899cc4635f01922b252a8129ff72d59b81bbfcab15abe3','ab76b9cbf342d0d1a17f55340ced7910bb246544bdb344ca1827f50cbef87baf',520)

d0b_pin=('step-d0b-azure-retry-suppression-i070cm','8bc6166e4443d153f8125f1f72fb16fc2b7356ce5bedb44ce912cfb9c7d0bdaf','1c6fd99daf47e1a0abcd9b95aec517b14cfdf0c10323295aba2be97de60a5b38',536)

d1a_pin=('step-d1a-exact-graph-reproduction-inzp0I','1c6a12b888b7b967441f328ee832ba3c5578e0af8d865750c13e87b46e7248c7','6576f9d472827a796d1bd38db339acec36de862e9582cb3686702dfc2a6e94a2',455)

d1b1_r1_pin=('step-d1b1-install-audit-CuXqr1','879387d6da01bbfe3f406d7df17705fdc0ebe3be975abb51599fed8f822029f9','3958229a0b621940b90178ef491055b07e6e271568a04e874d147bde63549ef1',466)

d1b1_r2_pin=('step-d1b1-install-audit-r2-8McuAV','b4b809bc68d360e007f6ac2f79ca1034937b2358161ee1d30a0f1f956d619670','70b31f88a65ed6792651969698526e078ddc73131bcb2e1467afad6e66d251f6',478)

d1b2_pin=('step-d1b2-exact-publication-8KqfzI','a521bf368dc223b664fd18609eca9753b49c759e7b2c077e1a923a012b9327c0','9c5003cb58fec1e63ceff36638f24e3ca342e7daa066713d8ffab3d70a9727a6',454)

d1b3a_pin=('step-d1b3a-native-review-6hUBtx','7a1452ef65bd1335b83a6d67ca931b0cb7d9baf8160fc0329273a82cb6c7f721','2d7943c78e4fac45a3960dc48aac7b27efdfc63308bc0faf21990d6cf9a8d557',530)

d1b3b_r1_pin=('step-d1b3b-native-build-hpdcGT','85c6bfb412afab45e462ac32356c39f044804bdd4f248a9a55a451f1efa6bdb5','9daa032b8a666751667608f8ee95bd3681422029d1ffffdc648d55548bc9d570',466)

d1b3b_r2_pin=('step-d1b3b-native-build-r2-nduDV1','1e66af653ea8d005b7c0564cf93ebe0c9b7be4f2898fa7a31236c090769f6bab','700b0855ea4e02574d54de9ac5da2c45688946e5f28fd2bad2bc3af03de34767',494)

d1b3b_r3_pin=('step-d1b3b-native-build-r3-2GhVHe','75d0eb174d55034aadd29a654d129eb4aa5a48b8366fd72f32da89970049055b','d193fcad794e5014c5ed843b285bf7115cfeae45c23222904ad5b0ef0931930d',516)

d1b3c1_pin=('step-d1b3c1-production-install-0jtine','62f4be14e784a2b5c673d116f650c269d9972a1994d90dfb7a6ca8eaf7d445fd','84f4ea154e7bf2bcb42f46eac20b6d10b8b53581cef98bb334d5e249530c52ce',505)

d1b3c2a_pin=('step-d1b3c2a-production-toolchain-19OLJ0','c091b21dbbd0887f9921cdaa4fa23c5107e63a181a01cdb494f55e4f6b40fcd3','e3db300b7527cecbbd8b651ba85f34647e75a5078e5f4e7412276405aadfb292',640)

d1b3c2b_pin=('step-d1b3c2b-production-native-yW4VQ6','bfc4f0d2536ff7ae9df7e1014ce3a8f0f0dfb0285b1dcd8b6e6bbca7f651f389','e44fc047d74e6484c41a6a842cae1305e7410b99da1fc8f0fd8de4bced7f29e3',535)

d1b3d_pin=('step-d1b3d-lifecycle-policy-83kpFI','fbf5c15917e79444ace5947ae997bd9ea082112d2648557ee2ec79fca2923955','b43bb70a8529d934e61018982313c0eaabc8020332bc307074213b0d9738bc33',568)

d1b3e_pin=('step-d1b3e-policy-proof-buPMWD','bcc722450e8f45e1df412d7bf77b97a71236a0e446c3a8ac695a3fb981c0de6d','a60536ca8083f6c140898d6c1a636366e3b06522b52686ed04eb55a9d848c387',546)

d1b3g_pin=('step-d1b3g-strict-install-Y9z4Ge','390e4abc6408108f547796ba30ee60d517f1cc626ef307864eab56044d1365f9','f56e8ab9865cd32a0be701ae8c89443bdbe0ef3c101d6dc785df7e8646d04bad',594)

d2a1_r1_pin=('step-d2a1-resource-gate-I9pAne','46ca3c76bec65f33b6fe0113d70df9fae64fc2f9bdef2a15b20235db85afe066','2a21c8c126f68d84cd1c6fbde3cbb7342f3730cea539189c3ce9032e6f85f703',531)

d2a1_r2_pin=('step-d2a1-resource-gate-r2-nqaoLS','dc27769eef842fb918f41b49752c7aa2e64f7dcf5e279314bcefb225bfe69a25','a4b854d5eefa26cb081fe34aca2744863c9c0ef2620d39c3f225378bb49a0b81',542)

d2a2_r1_pin=('step-d2a2-operation-budget-kcy9m7','b9750aaa596139629b1c36c59e880c4a8f6496ebcca0a1a8ad167ea859e1fb1a','3534e0b70333d1839ab7791ca101f65b5765a0386dc1ccbf88581348a5844d61',534)

d2a2_r2_pin=('step-d2a2-operation-budget-r2-7AQ97g','dbd330c04401c5bf8641bd514e458655bf2be6476247c7c7049a61aa2d1cb3a5','52b45d0f63cc2b95991175b026e8a7a1ec186ba6a4132c1714a77cb443eba7ef',554)

d2a3_pin=('step-d2a3-bounded-json-VqdML7','7beac95373145293167b98b969550d25f6b59439f4e6aa1f479711a96792440d','e40e39a0a23b62989393ec303856438eb6a8d5f32794379f89c7f0ee1fdd4303',562)

d2a4_pin=('step-d2a4-response-ownership-2BnxI7','f7494bfaeb64f97a60bb1fdd6cb22f6dafb511dda347f130be406d162a399dd8','e01a0d048cecbc6a6f7adc4d2f7d318cf8e5dd339d3a5d5ad95528b781a869c8',570)

d2a5_pin=('step-d2a5-bounded-teardown-jcYwir','c1ee869f1914548eab9eea8a5e7c9a99e00683182de17721331820da8dbe5698','1c37bf8fbd5aaba78ec4817f0ff71f58a6d0d9e2a76955017c88af8be72d0ec0',578)

d2a6_pin=('step-d2a6-phase-timers-fAB4ZA','eb693622c4c4a047a7247e8f994b312a289d0b8a8191da2f684ac2193b38eede','67692c2e7c99ccc212dac2f1c3166d4b8da2b0e88aa148f6673dbba6524a64b3',586)

d2a7_pin=('step-d2a7-retry-policy-gxmqCh','4e0e5230d1e632ef053a17e6627ea0aeea69c21fd16e7896de0df11308f45b76','c402add7f41e0b9712dabf908da9c38b01479f3863f913b446db7d0dd35b92b2',594)

d2a8a_r1_pin=('step-d2a8a-undici-owned-json-RD2gHR','ff3cbeab3d8441d65bc3ee7ea9606d765a1713dfe04728a05e9c069784c6db01','e1bf8ec8f564e49a58204eace6bc735beecf2d78a3b87c57d837d500cd5b6c36',599)

d2a8a_r2_pin=('step-d2a8a-undici-owned-json-r2-FWhKlb','6f8c63f44c5643b1add4ca9c5cc3cfc16e9e3ab4a27ad651e6cdce3ad7d37960','2f429aa0b10b24d7d74decd5752c59eeddd9ca19b6fa33bd5200589f365317b8',617)

d2a8b_pin=('step-d2a8b-transport-source-IPqkIz','11259088ef55f66d2e5feaf95fe8815a0d62b8e2fef4f81735f5943718dca55c','28b070d17ef83790eb4092f19392910fc1153f52e6247700db8151aa6d2c7fe0',651)

d2a8c_pin=('step-d2a8c-direct-tls-si179T','18c7bfa55dd4fdeb83e32fe7cac0d8294492bf86ed7135b730fcf5a1ddc1e1cb','cc098cac0f19ebadb4102bc6c2b60ad8dbc1f7510e1f9320aac9a9a3ba760835',666)

d2a8d_r1_pin=('step-d2a8d-mutual-tls-f2bGG9','3d73641411a6167d1343f30dcb0da270f0e30d99505d2753840f849bd4e9be0c','8bf71feacb447e4f20ad9c46ae71e2460a4f74103396b682baf525968112f3c1',671)

d2a8d_r2_pin=('step-d2a8d-mutual-tls-r2-ZlYRZx','2591b80e21f66861af9e9e4419faeaf6b2d128ef75f03ba6f67ac36869f135e8','9ba2a14ae7c689680552ed05967f18af6630bfef2b6193e559dda081c891f166',698)

d2a8e_pin=('step-d2a8e-scoped-api-tls-iz1uy7','8c1af96fe764a114e739bda6715c44c2100d9483e2c838b530050c6c82f04198','fe2e26164e632eb8e1bb3869b2b40fae0dea182c89723ef3e4ea5dd4430e63e7',706)

d2a8f_r1_pin=('step-d2a8f-proxy-selection-dkOsVY','01d1420f4d357c8e73a48b5815bc973234cddbedee15d61783de2de4fa8f995c','d8154e337344f2f66fcbac60812671176a6765a0dbdbab87a624075b3b25e077',705)

d2a8f_r2_pin=('step-d2a8f-proxy-selection-r2-T8dusF','c86444592398728a079620a333b5f46c6d119205282e18f886b996e15677eb8d','5435df3bbcad18e53b270a5289d456ce3782a1b9001ab38968ed496bf29108e3',724)

d2a8g_pin=('step-d2a8g-proxy-connect-5VK0lO','361b277d04c4513ba3e9b6b0d03c5d52ce8ce6e0c098a145ff4671c3c29fca40','4bef500a18fddbe7b0a18aa3f6e77a2ee48b24ec1f76533285a48eb478cf5dc1',736)

d2a8h_pin=('step-d2a8h-owned-proxy-json-U5HyI0','0e97bc61931c22871b3cc4ec2f5057e9bdb80335e03a598bb7aca2cfc00e9283','1a1140a0d3fc1da842a299fb8ec04ca7a8728cd03eb8216f1282713e7aa8d261',746)

d2a8i_pin=('step-d2a8i-proxy-mutual-tls-YMWEyi','3f8fe585ead8467594e11c0de7ad4eddb3bed450517a50ec6ee7a504e4a84fad','5549e772b2350a35ea9548981962653857728238ecdba01d751c0660b7c20e7f',756)

d2a8j_pin=('step-d2a8j-scoped-proxy-tls-NSHSkZ','ef7570e2b469e458f513c82df5ff879c93e4056e410db4d360cb1e46bf1ff4b8','0555ff0e322aa657720f0478cd9ad43d64ff83862f9e326f4547b53d25981f73',766)

d2a8k1_pin=('step-d2a8k1-phase-events-arXKQg','1693b8592960c0416e216d86887d4cb4f0db4a02a114baa55e13c95951dc4d99','1cdb9f81385f6ac5a573b9d20e638135cd6c1be0e115f2eb45f2938cce040a24',777)

d2a8k2a_pin=('step-d2a8k2a-pending-tls-EEgBI8','4d47d12168dbe087b7519e0d6b36cfe7bff38f508f76421c8504d9c40e83a996','53af1c479001fdc827890c33204f21c231a34d18859a9279ec3251c3a730c36d',787)

d2a8k2b1_r2_pin=('step-d2a8k2b1-direct-ownership-r2-4bEk9Y','0b46c670f80e17113ffd24b1c9cacce4cade4566905707ff534f48453839c8a6','b983725c2123a19daf78eea2fae08c113079886977ffb5f4d79986911ff3d661',680)

def evidence(label):
    prior=[]; transport=[]; driver=None
    for n,mh,zh,count in [*pins,failure_pin,accepted_pin,sdk_pin,b1_r1_pin,b1_r2_pin,b1b_pin,b2a_pin,b2b_pin,b2c_r1_pin,b2c_r2_pin,b2d_pin,b2e1_pin,b2e2_r1_pin,b2e2_r2_pin,b2e3_r1_pin,b2e3_r2_pin,b3a_pin,maintenance_pin,b3b_pin,b3c1_pin,b3c1b_pin,b3c2a_pin,b3c2b_pin,b3c3a_pin,b3c3b_pin,b3c3c_pin,b3c4_pin,b4a1_pin,b4a2_pin,b4a3_pin,b4b1_pin,b4b2_pin,b4c1_pin,b4c2_pin,b4d1_pin,b4d2_pin,b4d3_pin,b4e1_pin,b4e2_pin,b5a_pin,c1a_pin,c1c1_pin,c1c2_r1_pin,c1c2_r2_pin,c1c2_r3_pin,c1c2_r4_pin,c2a1_pin,c2a2_r1_pin,c2a2_r2_pin,c2a3a_pin,c2a3b_pin,c2a4a_pin,c2a4b1_pin,c2a4b2_r1_pin,c2a4b2_r2_pin,c2a4b3a_pin,c2a4c1_pin,c2a4c2_pin,c2a4d1_pin,c2a4d2_pin,c2a4d2b_pin,c2a5a_pin,c2a5b1_pin,c2a5b2_r1_pin,c2a5b2_r2_pin,c2a5b3_pin,c2a5b4_pin,c2a5c1_pin,c2a5c2_r1_pin,c2a5c2_r2_pin,c2a5c3_pin,c2a5d1_r1_pin,c2a5d1_r2_pin,c2a5d2_pin,c2a6a_r1_pin,c2a6a_r2_pin,c2b2a_pin,c2b2b1_pin,c2b2b2_r1_pin,c2b2b2_r2_pin,c2b2b3_pin,c2b2b4a_pin,c2b2b4b1_pin,c2b2b4b2_r1_pin,c2b2b4b2_r2_pin,c2b2b4c1_pin,c2b2b4c2_pin,c2b2b4c3a_r1_pin,c2b2b4c3a_r2_pin,c2b2b4c3a_r3_pin,clock_diagnostic_pin,clock_diagnostic_r2_pin,clock_diagnostic_r3_pin,clock_diagnostic_r4_pin,clock_diagnostic_r5_pin,c2b2b4c3a_r4_pin,c2b2b4c3b_pin,c2b2b4c3c_pin,c2b2b4c3d_pin,c2b2b4c3d1_pin,c2b2b4c3d2_pin,c2b2b4c3d3_pin,c2b2b4c3d4_pin,d0b_pin,d1a_pin,d1b1_r1_pin,d1b1_r2_pin,d1b2_pin,d1b3a_pin,d1b3b_r1_pin,d1b3b_r2_pin,d1b3b_r3_pin,d1b3c1_pin,d1b3c2a_pin,d1b3c2b_pin,d1b3d_pin,d1b3e_pin,d1b3g_pin,d2a1_r1_pin,d2a1_r2_pin,d2a2_r1_pin,d2a2_r2_pin,d2a3_pin,d2a4_pin,d2a5_pin,d2a6_pin,d2a7_pin,d2a8a_r1_pin,d2a8a_r2_pin,d2a8b_pin,d2a8c_pin,d2a8d_r1_pin,d2a8d_r2_pin,d2a8e_pin,d2a8f_r1_pin,d2a8f_r2_pin,d2a8g_pin,d2a8h_pin,d2a8i_pin,d2a8j_pin,d2a8k1_pin,d2a8k2a_pin,d2a8k2b1_r2_pin]:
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
    write('c2b2b4c3d4-'+label+'.json',prior[104:105]); write('c2b2b4c3d4-transport-'+label+'.json',transport[104:105])
    write('d0b-'+label+'.json',prior[105:106]); write('d0b-transport-'+label+'.json',transport[105:106])
    write('d1a-'+label+'.json',prior[106:107]); write('d1a-transport-'+label+'.json',transport[106:107])
    write('d1b1-r1-'+label+'.json',prior[107:108]); write('d1b1-r1-transport-'+label+'.json',transport[107:108])
    write('d1b1-r2-'+label+'.json',prior[108:109]); write('d1b1-r2-transport-'+label+'.json',transport[108:109])
    write('d1b2-'+label+'.json',prior[109:110]); write('d1b2-transport-'+label+'.json',transport[109:110])
    write('d1b3a-'+label+'.json',prior[110:111]); write('d1b3a-transport-'+label+'.json',transport[110:111])
    write('d1b3b-r1-'+label+'.json',prior[111:112]); write('d1b3b-r1-transport-'+label+'.json',transport[111:112])
    write('d1b3b-r2-'+label+'.json',prior[112:113]); write('d1b3b-r2-transport-'+label+'.json',transport[112:113])
    write('d1b3b-r3-'+label+'.json',prior[113:114]); write('d1b3b-r3-transport-'+label+'.json',transport[113:114])
    write('d1b3c1-'+label+'.json',prior[114:115]); write('d1b3c1-transport-'+label+'.json',transport[114:115])
    write('d1b3c2a-'+label+'.json',prior[115:116]); write('d1b3c2a-transport-'+label+'.json',transport[115:116])
    write('d1b3c2b-'+label+'.json',prior[116:117]); write('d1b3c2b-transport-'+label+'.json',transport[116:117])
    write('d1b3d-'+label+'.json',prior[117:118]); write('d1b3d-transport-'+label+'.json',transport[117:118])
    write('d1b3e-'+label+'.json',prior[118:119]); write('d1b3e-transport-'+label+'.json',transport[118:119])
    write('d1b3g-'+label+'.json',prior[119:120]); write('d1b3g-transport-'+label+'.json',transport[119:120])
    write('d2a1-r1-'+label+'.json',prior[120:121]); write('d2a1-r1-transport-'+label+'.json',transport[120:121])
    write('d2a1-r2-'+label+'.json',prior[121:122]); write('d2a1-r2-transport-'+label+'.json',transport[121:122])
    write('d2a2-r1-'+label+'.json',prior[122:123]); write('d2a2-r1-transport-'+label+'.json',transport[122:123])
    write('d2a2-r2-'+label+'.json',prior[123:124]); write('d2a2-r2-transport-'+label+'.json',transport[123:124])
    write('d2a3-'+label+'.json',prior[124:125]); write('d2a3-transport-'+label+'.json',transport[124:125])
    write('d2a4-'+label+'.json',prior[125:126]); write('d2a4-transport-'+label+'.json',transport[125:126])
    write('d2a5-'+label+'.json',prior[126:127]); write('d2a5-transport-'+label+'.json',transport[126:127])
    write('d2a6-'+label+'.json',prior[127:128]); write('d2a6-transport-'+label+'.json',transport[127:128])
    write('d2a7-'+label+'.json',prior[128:129]); write('d2a7-transport-'+label+'.json',transport[128:129])
    write('d2a8a-r1-'+label+'.json',prior[129:130]); write('d2a8a-r1-transport-'+label+'.json',transport[129:130])
    write('d2a8a-r2-'+label+'.json',prior[130:131]); write('d2a8a-r2-transport-'+label+'.json',transport[130:131])
    write('d2a8b-'+label+'.json',prior[131:132]); write('d2a8b-transport-'+label+'.json',transport[131:132])
    write('d2a8c-'+label+'.json',prior[132:133]); write('d2a8c-transport-'+label+'.json',transport[132:133])
    write('d2a8d-r1-'+label+'.json',prior[133:134]); write('d2a8d-r1-transport-'+label+'.json',transport[133:134])
    write('d2a8d-r2-'+label+'.json',prior[134:135]); write('d2a8d-r2-transport-'+label+'.json',transport[134:135])
    write('d2a8e-'+label+'.json',prior[135:136]); write('d2a8e-transport-'+label+'.json',transport[135:136])
    write('d2a8f-r1-'+label+'.json',prior[136:137]); write('d2a8f-r1-transport-'+label+'.json',transport[136:137])
    write('d2a8f-r2-'+label+'.json',prior[137:138]); write('d2a8f-r2-transport-'+label+'.json',transport[137:138])
    write('d2a8g-'+label+'.json',prior[138:139]); write('d2a8g-transport-'+label+'.json',transport[138:139])
    write('d2a8h-'+label+'.json',prior[139:140]); write('d2a8h-transport-'+label+'.json',transport[139:140])
    write('d2a8i-'+label+'.json',prior[140:141]); write('d2a8i-transport-'+label+'.json',transport[140:141])
    write('d2a8j-'+label+'.json',prior[141:142]); write('d2a8j-transport-'+label+'.json',transport[141:142])
    write('d2a8k1-'+label+'.json',prior[142:143]); write('d2a8k1-transport-'+label+'.json',transport[142:143])
    write('d2a8k2a-'+label+'.json',prior[143:144]); write('d2a8k2a-transport-'+label+'.json',transport[143:144])
    write('d2a8k2b1-r2-'+label+'.json',prior[144:145]); write('d2a8k2b1-r2-transport-'+label+'.json',transport[144:145])
    need(len(prior)==145,'prior manifest count mismatch')
    need(sum(len(x['entries']) for x in prior[:19]+prior[20:])==54441 and len(prior[19]['entries'])==43,'prior PR26 artifact count mismatch')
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


def temp_inventory(directory):
    # Metadata only: never copy or read potentially retained fixture keys.
    need(directory.is_dir() and not directory.is_symlink(),'unsafe temporary directory')
    rows={}
    def walk_error(error):
        raise error
    for parent,dirs,files in os.walk(directory,followlinks=False,onerror=walk_error):
        for name in sorted(dirs+files):
            p=Path(parent)/name
            st=p.lstat()
            rel=p.relative_to(directory).as_posix()
            kind='directory' if stat.S_ISDIR(st.st_mode) else 'file' if stat.S_ISREG(st.st_mode) else 'symlink' if stat.S_ISLNK(st.st_mode) else 'other'
            rows[rel]={'kind':kind,'mode':stat.S_IMODE(st.st_mode),'size':st.st_size}
            need(len(rows)<=4096,'temporary metadata entry limit exceeded')
    return rows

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

def installed_projection(wd,pkgs,inv,include_dev=False):
    hidden=json_strict(safe(wd,'node_modules/.package-lock.json').read_bytes());need(hidden.get('lockfileVersion') in (2,3),'unexpected hidden lock version');h=hidden['packages']
    expected={loc for loc,row in pkgs.items() if loc and (include_dev or not row.get('dev',False))}-{'node_modules/fsevents'}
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


def retained_by_digest(pin,h):
    d=checked_dir(root,pin[0])
    ms=[p for p in d.iterdir() if regular(p) and p.name.endswith('.sha256') and digest(p)==pin[1]]
    need(len(ms)==1,'retained manifest not uniquely identified')
    matches=sorted(n for n,v in manifest(ms[0]).items() if v==h)
    need(bool(matches),'retained artifact digest not found '+h)
    raw=safe(d,matches[0]).read_bytes()
    need(sha(raw)==h,'retained artifact digest mismatch')
    return raw,matches

def run_graph():
    need(sys.platform=='linux' and platform.machine()=='x86_64','expected Linux x86_64')
    node,cli=toolchain();troot=cli.parent.parent
    accepted=checked_dir(root,c2a1_pin[0]);orig=checked_dir(accepted,'scratch/official')
    pinned=safe(accepted,'workspace-inventory.json').read_bytes()
    need(sha(pinned)=='eb46bb143fa21abf671c976525fac429357059c05cf5c5319a8002517e9a978d','official inventory pin mismatch')
    official=json_strict(pinned);observed=stage_inventory(orig);write('official-original-before.json',observed);need(observed==official,'official tree changed')
    install=checked_dir(root,c2b2b1_pin[0]);source=checked_dir(install,'scratch/five-direct')
    pin=safe(install,'workspace-inventory.json').read_bytes()
    need(sha(pin)=='b295344ba32d7331840bca1cd257d93a3ba9472d5fa7139f3399edf4ba2bddac' and pin==safe(install,'workspace-final-inventory.json').read_bytes(),'five-direct inventory pin mismatch')
    expected=json_strict(pin);observed=stage_inventory(source);write('five-direct-original-before.json',observed);need(len(observed)==21817 and observed==expected,'five-direct tree changed')
    tool_before=stage_inventory(troot);write('npm-tree-before.json',tool_before)
    try:
        cm=git('show',topic+':'+manager+'package.json');cl=git('show',topic+':'+manager+'package-lock.json')
        original_manifest=git('show',previous_topic+':'+manager+'package.json')
        need(sha(original_manifest)=='81352cf929558dff73e60ddb1291571a0a2aca530e55c19c46f32f28c513743d','original manifest pin mismatch')
        need(sha(cm)=='fc6f9e182a7810b1ee46b65cdee7c13d385ac9da214192b67bde7178b96c2580' and sha(cl)=='46b0d8a5b5bee7a9c8f5bb4bb80b60ce940d1038fd4e91ffcd3122fdc3ee7af5','published bytes differ')
        need(original_manifest==safe(source,'package.json').read_bytes() and cl==safe(source,'package-lock.json').read_bytes(),'accepted installation differs')
        cg=graph(json_strict(cm),json_strict(cl))
        r2=checked_dir(root,d1b1_r2_pin[0]);fresh=checked_dir(r2,'scratch/candidate')
        fresh_expected=json_strict(safe(r2,'workspace-final-inventory.json').read_bytes())
        need(fresh_expected==expected,'R2 inventory differs from retained candidate')
        fresh_before=stage_inventory(fresh);write('r2-original-before.json',fresh_before);need(fresh_before==expected,'R2 original changed')
        try:
            lifecycle=json_strict(safe(r2,'candidate-lifecycle-inventory.json').read_bytes())
            hooks={loc:row for loc,row in lifecycle.items() if row.get('lock_hasInstallScript') or any(k in row.get('scripts',{}) for k in ('preinstall','install','postinstall'))}
            need(set(hooks)=={'node_modules/cpu-features','node_modules/ssh2'},'unexpected installation hooks')
            need(hooks['node_modules/cpu-features']['scripts']=={'install':'node buildcheck.js > buildcheck.gypi && node-gyp rebuild'} and hooks['node_modules/ssh2']['scripts']=={'install':'node install.js'},'unexpected hook commands')
            write('applicable-hooks.json',hooks)
            review=checked_dir(root,d1b3a_pin[0])
            need(hooks==json_strict(safe(review,'applicable-hooks.json').read_bytes()),'reviewed hook inventory differs')
            identities=json_strict(safe(review,'native-source-identities.json').read_bytes())
            need(len(identities)==62,'review source count')
            for i in identities:
                need(i['sha256']==expected[i['path']]['sha256']==digest(safe(fresh,i['path']))==digest(safe(review,i['archive'])),'reviewed source identity differs')
            need(not [p for p,r in expected.items() if r['kind']=='file' and p.endswith('.node')],'preexisting native binary')
            headers=checked_dir(node.parent.parent,'include/node')
            header_inventory=stage_inventory(headers);write('node-headers-before.json',header_inventory)
            need(header_inventory==json_strict(safe(review,'node-headers-before.json').read_bytes()),'reviewed header inventory differs')
            prod=checked_dir(root,d1b3c1_pin[0])
            prodtree=checked_dir(prod,'scratch/production')
            prodbytes=safe(prod,'production-inventory.json').read_bytes()
            need(sha(prodbytes)=='fb3a129ab8db395cb0a36a146dd5a0b6eba78d7849c4cffa93f7f7333a65f68f','production inventory pin mismatch')
            need(prodbytes==safe(prod,'production-final-inventory.json').read_bytes()==safe(prod,'production-end-inventory.json').read_bytes(),'accepted production inventory mismatch')
            prodexpected=json_strict(prodbytes)
            prodbefore=stage_inventory(prodtree);write('production-original-before.json',prodbefore)
            need(len(prodbefore)==11314 and prodbefore==prodexpected,'production original changed')
            need(safe(prodtree,'package.json').read_bytes()==original_manifest and safe(prodtree,'package-lock.json').read_bytes()==cl,'production dependency bytes differ')
            projection=installed_projection(prodtree,cg,prodbefore);write('production-package-identities.json',projection)
            need(projection==json_strict(safe(prod,'production-package-identities.json').read_bytes()) and len(projection)==194,'production identity mismatch')
            need(not any(row['name']=='node-gyp' for row in projection.values()),'unexpected production node-gyp')
            need(not [p for p,row in prodbefore.items() if row['kind']=='file' and p.endswith('.node')],'unexpected production native output')
            need(tool_before==json_strict(safe(prod,'npm-tree-before.json').read_bytes())==json_strict(safe(prod,'npm-tree-after.json').read_bytes()),'npm tool tree differs from accepted production install')
            prior_tool=checked_dir(root,d1b3c2a_pin[0])
            need(tool_before==json_strict(safe(prior_tool,'npm-tree-before.json').read_bytes())==json_strict(safe(prior_tool,'npm-tree-after.json').read_bytes()),'reviewed npm tree mismatch')
            sources=json_strict(safe(prior_tool,'npm-tool-source-identities.json').read_bytes())
            need(len(sources)==129,'reviewed npm source count mismatch')
            for i in sources:
                need(i['sha256']==tool_before[i['path']]['sha256']==digest(safe(troot,i['path']))==digest(safe(prior_tool,i['archive'])),'reviewed npm tool source differs')
            gyp=safe(troot,'node_modules/node-gyp/bin/node-gyp.js')
            wrapper=safe(troot,'node_modules/@npmcli/run-script/lib/node-gyp-bin/node-gyp')
            need(json_strict(safe(troot,'node_modules/node-gyp/package.json').read_bytes())['version']=='12.4.0','bundled gyp version changed')
            need(hooks==json_strict(safe(prod,'production-applicable-hooks.json').read_bytes()),'production hooks differ from review')
            prior_native=checked_dir(root,d1b3c2b_pin[0])
            native_tree=checked_dir(prior_native,'scratch/production-native')
            native_bytes=safe(prior_native,'copy-built.json').read_bytes()
            need(sha(native_bytes)=='980379b19e16ac2c7d9bfc3480ddd75184b26bb6efb9b375da01140169875f36','built production inventory pin mismatch')
            need(native_bytes==safe(prior_native,'copy-final.json').read_bytes()==safe(prior_native,'copy-end.json').read_bytes(),'accepted native inventories differ')
            native_before=stage_inventory(native_tree);write('native-original-before.json',native_before)
            need(native_before==json_strict(native_bytes),'accepted native tree changed')
            need(tool_before==json_strict(safe(prior_native,'npm-tree-before.json').read_bytes())==json_strict(safe(prior_native,'npm-tree-after.json').read_bytes()),'accepted native toolchain differs')
            prior_policy=checked_dir(root,d1b3d_pin[0])
            need(tool_before==json_strict(safe(prior_policy,'npm-tree-before.json').read_bytes())==json_strict(safe(prior_policy,'npm-tree-after.json').read_bytes()),'reviewed policy npm tree mismatch')
            collected=json_strict(safe(prior_policy,'npm-policy-source-identities.json').read_bytes())
            need(len(collected)==56,'policy source count mismatch')
            for i in collected:
                need(i['sha256']==tool_before[i['path']]['sha256']==digest(safe(troot,i['path']))==digest(safe(prior_policy,i['archive'])),'reviewed policy source differs')
            need(original_manifest==safe(prior_policy,'published-package.json').read_bytes(),'original manifest differs')
            proof=checked_dir(root,d1b3e_pin[0])
            need(cm==safe(proof,'full-candidate-package.json').read_bytes()==safe(proof,'production-candidate-package.json').read_bytes(),'published manifest differs from accepted candidate')
            root_package=json_strict(cm)
            proposed={'cpu-features@0.0.4':True,'ssh2@1.11.0':True}
            need(root_package.pop('allowScripts',None)==proposed and root_package==json_strict(original_manifest),'policy-only change mismatch')
            need(not set(root_package.get('scripts',{}))&{'preinstall','install','postinstall','prepublish','preprepare','prepare','postprepare'},'unexpected root lifecycle')
            write('adopted-policy.json',proposed)
            (run/'adopted-package.json').write_bytes(cm)
            strict_run=checked_dir(root,d1b3g_pin[0])
            strict_trees={}
            strict_inventories={}
            for label,pin,entries in [('production','61688e179bf15b62a8ac805b7062f2da6b9ffd93d86cbf8184fe7016cc723f85',11395),('full','29533b5bbecff52142570c6e262934a80ba3fc24e2609dffdbe571946456e10a',21898)]:
                raw=safe(strict_run,label+'-built.json').read_bytes()
                need(sha(raw)==pin and raw==safe(strict_run,label+'-final.json').read_bytes()==safe(strict_run,label+'-end.json').read_bytes(),'accepted strict tree inventory differs')
                tree=checked_dir(strict_run,'scratch/'+label)
                inv=stage_inventory(tree);write('strict-'+label+'-original-before.json',inv)
                need(len(inv)==entries and inv==json_strict(raw),'accepted strict physical tree changed')
                need(safe(tree,'package.json').read_bytes()==cm and safe(tree,'package-lock.json').read_bytes()==cl,'strict tree dependency bytes changed')
                strict_trees[label]=tree;strict_inventories[label]=inv
            need(tool_before==json_strict(safe(strict_run,'npm-tree-before.json').read_bytes())==json_strict(safe(strict_run,'npm-tree-after.json').read_bytes()),'strict toolchain differs')
            original_cache=checked_dir(r2,'scratch/cache/_cacache')
            cache_before=stage_inventory(original_cache);write('original-cache-before.json',cache_before)
            need(cache_before==json_strict(safe(strict_run,'original-cache-before.json').read_bytes())==json_strict(safe(strict_run,'original-cache-after.json').read_bytes()),'original cache differs')
            scratch=run/'scratch';scratch.mkdir()
            work=scratch/'candidate';shutil.copytree(strict_trees['full'],work,symlinks=True,copy_function=shutil.copy2)
            initial=stage_inventory(work);write('candidate-copy-before.json',initial);need(initial==strict_inventories['full'],'candidate copy differs')
            prior_gate=checked_dir(root,d2a1_r2_pin[0])
            prior_gate_tree=checked_dir(prior_gate,'scratch/candidate')
            prior_gate_raw=safe(prior_gate,'candidate-final.json').read_bytes()
            need(sha(prior_gate_raw)=='ff5bb6a05a6499525256f168f297017531d9f8fbf29c1935a1e0545c58126b02' and prior_gate_raw==safe(prior_gate,'candidate-compiled.json').read_bytes()==safe(prior_gate,'candidate-end.json').read_bytes(),'accepted gate inventory differs')
            prior_gate_before=stage_inventory(prior_gate_tree);write('prior-gate-before.json',prior_gate_before)
            need(prior_gate_before==json_strict(prior_gate_raw),'accepted gate physical tree changed')
            retained_paths={}
            for rel,archive in [('common/httpResourceGate.ts','candidate-source.ts'),('test/common/httpResourceGate.test.ts','candidate-test.ts')]:
                raw=git('show',topic+':'+manager+rel)
                need(raw==safe(prior_gate,archive).read_bytes(),'published gate differs from accepted candidate')
                target=work/rel;target.parent.mkdir(parents=True,exist_ok=True)
                with target.open('xb') as f:f.write(raw)
                retained_paths[rel]=raw
            prior_budget=checked_dir(root,d2a2_r2_pin[0])
            prior_budget_tree=checked_dir(prior_budget,'scratch/candidate')
            prior_budget_raw=safe(prior_budget,'candidate-final.json').read_bytes()
            need(sha(prior_budget_raw)=='8af3bfbbd5b1da736456385606e1ddc5a255d37843620abb172a3b2f1f716985' and prior_budget_raw==safe(prior_budget,'candidate-compiled.json').read_bytes()==safe(prior_budget,'candidate-end.json').read_bytes(),'accepted budget inventory differs')
            prior_budget_before=stage_inventory(prior_budget_tree);write('prior-budget-before.json',prior_budget_before)
            need(len(prior_budget_before)==21914 and prior_budget_before==json_strict(prior_budget_raw),'accepted budget physical tree changed')
            for rel,archive in [('common/httpOperationBudget.ts','candidate-source.ts'),('test/common/httpOperationBudget.test.ts','candidate-test.ts')]:
                raw=git('show',topic+':'+manager+rel)
                need(raw==safe(prior_budget,archive).read_bytes(),'published budget differs from accepted candidate')
                target=work/rel;target.parent.mkdir(parents=True,exist_ok=True)
                with target.open('xb') as f:f.write(raw)
                retained_paths[rel]=raw
            prior_json=checked_dir(root,d2a3_pin[0])
            prior_json_tree=checked_dir(prior_json,'scratch/candidate')
            prior_json_raw=safe(prior_json,'candidate-final.json').read_bytes()
            need(sha(prior_json_raw)=='bb5fc04172d81a643e4364f086e97ba2bddc640f3b993f6696255d8a60a2c84b' and prior_json_raw==safe(prior_json,'candidate-compiled.json').read_bytes()==safe(prior_json,'candidate-end.json').read_bytes(),'accepted JSON inventory differs')
            prior_json_before=stage_inventory(prior_json_tree);write('prior-json-before.json',prior_json_before)
            need(len(prior_json_before)==21918 and prior_json_before==json_strict(prior_json_raw),'accepted JSON physical tree changed')
            for rel,archive in [('common/httpBoundedJson.ts','candidate-source.ts'),('test/common/httpBoundedJson.test.ts','candidate-test.ts')]:
                raw=git('show',topic+':'+manager+rel)
                need(raw==safe(prior_json,archive).read_bytes(),'published JSON differs from accepted candidate')
                target=work/rel;target.parent.mkdir(parents=True,exist_ok=True)
                with target.open('xb') as f:f.write(raw)
                retained_paths[rel]=raw
            prior_owner=checked_dir(root,d2a4_pin[0])
            prior_owner_tree=checked_dir(prior_owner,'scratch/candidate')
            prior_owner_raw=safe(prior_owner,'candidate-final.json').read_bytes()
            need(sha(prior_owner_raw)=='880950ea40a34331ba284b61c052929cf340e7aaa9451fe3ab57d989d34fbdc9' and prior_owner_raw==safe(prior_owner,'candidate-compiled.json').read_bytes()==safe(prior_owner,'candidate-end.json').read_bytes(),'accepted ownership inventory differs')
            prior_owner_before=stage_inventory(prior_owner_tree);write('prior-owner-before.json',prior_owner_before)
            need(len(prior_owner_before)==21922 and prior_owner_before==json_strict(prior_owner_raw),'accepted ownership physical tree changed')
            for rel,archive in [('common/httpResponseOwnership.ts','candidate-source.ts'),('test/common/httpResponseOwnership.test.ts','candidate-test.ts')]:
                raw=git('show',topic+':'+manager+rel)
                need(raw==safe(prior_owner,archive).read_bytes(),'published ownership differs from accepted candidate')
                target=work/rel;target.parent.mkdir(parents=True,exist_ok=True)
                with target.open('xb') as f:f.write(raw)
                retained_paths[rel]=raw
            prior_teardown=checked_dir(root,d2a5_pin[0])
            prior_teardown_tree=checked_dir(prior_teardown,'scratch/candidate')
            prior_teardown_raw=safe(prior_teardown,'candidate-final.json').read_bytes()
            need(sha(prior_teardown_raw)=='f9730274d2b7c29ede97035b94a89b7f425c01294c176ecedd0b1e2a4eecd0b0' and prior_teardown_raw==safe(prior_teardown,'candidate-compiled.json').read_bytes()==safe(prior_teardown,'candidate-end.json').read_bytes(),'accepted teardown inventory differs')
            prior_teardown_before=stage_inventory(prior_teardown_tree);write('prior-teardown-before.json',prior_teardown_before)
            need(len(prior_teardown_before)==21926 and prior_teardown_before==json_strict(prior_teardown_raw),'accepted teardown physical tree changed')
            for rel,archive in [('common/httpBoundedTeardown.ts','candidate-source.ts'),('test/common/httpBoundedTeardown.test.ts','candidate-test.ts')]:
                raw=git('show',teardown_topic+':'+manager+rel)
                need(raw==safe(prior_teardown,archive).read_bytes(),'published teardown differs from accepted candidate')
                target=work/rel;target.parent.mkdir(parents=True,exist_ok=True)
                with target.open('xb') as f:f.write(raw)
                retained_paths[rel]=raw
            prior_phase=checked_dir(root,d2a6_pin[0])
            prior_phase_tree=checked_dir(prior_phase,'scratch/candidate')
            prior_phase_raw=safe(prior_phase,'candidate-final.json').read_bytes()
            need(sha(prior_phase_raw)=='18d76dd246024f03230e38b2bd385c3b2191f829ed270bf1aeccd25475d8f0b4' and prior_phase_raw==safe(prior_phase,'candidate-compiled.json').read_bytes()==safe(prior_phase,'candidate-end.json').read_bytes(),'accepted phase inventory differs')
            prior_phase_before=stage_inventory(prior_phase_tree);write('prior-phase-before.json',prior_phase_before)
            need(len(prior_phase_before)==21930 and prior_phase_before==json_strict(prior_phase_raw),'accepted phase physical tree changed')
            for rel,archive in [('common/httpPhaseTimer.ts','candidate-source.ts'),('test/common/httpPhaseTimer.test.ts','candidate-test.ts')]:
                raw=git('show',topic+':'+manager+rel)
                need(raw==safe(prior_phase,archive).read_bytes(),'published phase timer differs from accepted candidate')
                target=work/rel;target.parent.mkdir(parents=True,exist_ok=True)
                with target.open('xb') as f:f.write(raw)
                retained_paths[rel]=raw
            prior_retry=checked_dir(root,d2a7_pin[0])
            prior_retry_tree=checked_dir(prior_retry,'scratch/candidate')
            prior_retry_raw=safe(prior_retry,'candidate-final.json').read_bytes()
            need(sha(prior_retry_raw)=='15c8cd584997059cde10a861fdd250454ace618d70976e4a0938c66d7b3042e6' and prior_retry_raw==safe(prior_retry,'candidate-compiled.json').read_bytes()==safe(prior_retry,'candidate-end.json').read_bytes(),'accepted retry inventory differs')
            prior_retry_before=stage_inventory(prior_retry_tree);write('prior-retry-before.json',prior_retry_before)
            need(len(prior_retry_before)==21934 and prior_retry_before==json_strict(prior_retry_raw),'accepted retry physical tree changed')
            for rel,archive in [('common/httpRetryPolicy.ts','candidate-source.ts'),('test/common/httpRetryPolicy.test.ts','candidate-test.ts')]:
                raw=git('show',topic+':'+manager+rel)
                need(raw==safe(prior_retry,archive).read_bytes(),'published retry policy differs from accepted candidate')
                target=work/rel;target.parent.mkdir(parents=True,exist_ok=True)
                with target.open('xb') as f:f.write(raw)
                retained_paths[rel]=raw
            need(json_strict(safe(work,'node_modules/undici/package.json').read_bytes())['version']=='8.14.1','wrong Undici version')
            prior_undici=checked_dir(root,d2a8a_r1_pin[0])
            prior_undici_tree=checked_dir(prior_undici,'scratch/candidate')
            prior_undici_raw=safe(prior_undici,'candidate-end.json').read_bytes()
            need(sha(prior_undici_raw)=='e4bf8cb77f6e036f688f1634e5595d61406ba7c7ddf117f4ecb28d266b1429b8' and prior_undici_raw==safe(prior_undici,'candidate-compiled.json').read_bytes(),'R1 Undici inventory differs')
            prior_undici_before=stage_inventory(prior_undici_tree);write('prior-undici-r1-before.json',prior_undici_before)
            need(len(prior_undici_before)==21938 and prior_undici_before==json_strict(prior_undici_raw),'R1 physical tree changed')
            prior_undici_r2=checked_dir(root,d2a8a_r2_pin[0])
            prior_undici_r2_tree=checked_dir(prior_undici_r2,'scratch/candidate')
            prior_undici_r2_raw=safe(prior_undici_r2,'candidate-final.json').read_bytes()
            need(sha(prior_undici_r2_raw)=='396d27459de2b687f6bb5fdd8b19f50314bab5cb4f29c8f5b1ab7ee54d89db40' and prior_undici_r2_raw==safe(prior_undici_r2,'candidate-compiled.json').read_bytes()==safe(prior_undici_r2,'candidate-end.json').read_bytes(),'accepted R2 inventory differs')
            prior_undici_r2_before=stage_inventory(prior_undici_r2_tree);write('prior-undici-r2-before.json',prior_undici_r2_before)
            need(len(prior_undici_r2_before)==21938 and prior_undici_r2_before==json_strict(prior_undici_r2_raw),'accepted R2 physical tree changed')
            published_ids=[]
            for rel,archive in [('common/httpBoundedTeardown.ts','candidate-teardown-source.ts'),('test/common/httpBoundedTeardown.test.ts','candidate-teardown-test.ts'),('common/httpOwnedJsonGet.ts','candidate-source.ts'),('test/common/httpOwnedJsonGet.test.ts','candidate-test.ts')]:
                raw=git('show',owned_topic+':'+manager+rel)
                need(raw==safe(prior_undici_r2,archive).read_bytes(),'published R2 bytes differ '+rel)
                target=work/rel
                if rel in retained_paths:
                    need(target.read_bytes()==retained_paths[rel],'historical teardown copy changed')
                    target.write_bytes(raw)
                else:
                    target.parent.mkdir(parents=True,exist_ok=True)
                    with target.open('xb') as f:f.write(raw)
                retained_paths[rel]=raw
                name='published-'+archive
                (run/name).write_bytes(raw)
                published_ids.append({'path':manager+rel,'archive':name,'sha256':sha(raw),'git_blob':hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest(),'bytes':len(raw)})
            write('published-identities.json',published_ids)
            source_ids=[]
            for i,rel in enumerate(["package.json","index.js","types/index.d.ts","types/client.d.ts","types/connector.d.ts","types/dispatcher.d.ts","types/diagnostics-channel.d.ts","types/env-http-proxy-agent.d.ts","types/proxy-agent.d.ts","types/errors.d.ts","types/readable.d.ts","types/interceptors.d.ts","types/retry-handler.d.ts","lib/core/connect.js","lib/core/diagnostics.js","lib/core/errors.js","lib/core/request.js","lib/dispatcher/client.js","lib/dispatcher/client-h1.js","lib/dispatcher/client-h2.js","lib/dispatcher/dispatcher-base.js","lib/dispatcher/dispatcher.js","lib/dispatcher/env-http-proxy-agent.js","lib/dispatcher/proxy-agent.js","lib/dispatcher/agent.js","lib/api/api-request.js","lib/api/readable.js","lib/api/abort-signal.js","lib/interceptor/decompress.js","lib/interceptor/retry.js","lib/interceptor/redirect.js","lib/handler/retry-handler.js","lib/handler/redirect-handler.js"]):
                path='node_modules/undici/'+rel
                raw=safe(work,path).read_bytes()
                need(sha(raw)==initial[path]['sha256'] and len(raw)==initial[path]['size'],'Undici source differs from accepted tree '+rel)
                archive='undici-review-'+str(i).zfill(2)+('-'+Path(rel).name)
                (run/archive).write_bytes(raw)
                source_ids.append({'path':path,'archive':archive,'sha256':sha(raw),'bytes':len(raw)})
            write('undici-source-identities.json',source_ids)
            need(len(source_ids)==33,'Undici review source count differs')
            prior_transport=checked_dir(root,d2a8b_pin[0])
            prior_transport_tree=checked_dir(prior_transport,'scratch/candidate')
            prior_transport_raw=safe(prior_transport,'candidate-final.json').read_bytes()
            need(sha(prior_transport_raw)=='396d27459de2b687f6bb5fdd8b19f50314bab5cb4f29c8f5b1ab7ee54d89db40' and prior_transport_raw==safe(prior_transport,'candidate-compiled.json').read_bytes()==safe(prior_transport,'candidate-end.json').read_bytes(),'accepted transport replay inventory differs')
            prior_transport_before=stage_inventory(prior_transport_tree);write('prior-transport-before.json',prior_transport_before)
            need(len(prior_transport_before)==21938 and prior_transport_before==json_strict(prior_transport_raw),'accepted transport replay physical tree changed')
            need(source_ids==json_strict(safe(prior_transport,'undici-source-identities.json').read_bytes()),'reviewed source identities differ')
            for entry in source_ids:
                need(safe(run,entry['archive']).read_bytes()==safe(prior_transport,entry['archive']).read_bytes(),'reviewed source bytes differ')
            candidate_source="// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\n\nimport { checkServerIdentity, createSecureContext, PeerCertificate } from 'node:tls';\nimport { Client, Dispatcher, ProxyAgent } from 'undici';\n\nimport { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';\nimport { selectHttpsProxy } from './httpProxySelection';\n\nexport interface ProxyHttpsTrust {\n    readonly targetCa?: string;\n    readonly proxyCa?: string;\n    readonly targetClientCertificate?: string;\n    readonly targetClientKey?: string;\n}\n\nexport interface ProxyHttpsExchange {\n    get(path: string): Promise<Dispatcher.ResponseData>;\n    close(): Promise<void>;\n    destroy(): Promise<void>;\n}\n\nfunction identity(url: URL): string {\n    return url.hostname.replace(/^\\[(.+)\\]$/, '$1');\n}\n\n/**\n * One dedicated, verified HTTPS CONNECT exchange. Bind the origin at creation\n * and expose neither arbitrary dispatch nor caller proxy headers. Proxy and\n * destination trust are independent. The consumer must own the dispatcher\n * before creation and await cleanup. Raw request errors must be classified\n * by the owned exchange consumer. Optional paired client credentials are\n * confined to destination TLS; never copied to proxy TLS or CONNECT headers.\n * The generic entry point always verifies TLS; no retry or direct fallback.\n */\nexport function createProxyHttpsExchange(\n    origin: string,\n    proxyUrl: string,\n    trust: ProxyHttpsTrust,\n    budget: HttpOperationBudget\n): ProxyHttpsExchange {\n    return createExchange(origin, proxyUrl, trust, budget, true);\n}\n\n/** Explicit, configuration-bound Kubernetes API exception. Never use for OIDC, Azure or proxy TLS. */\nexport function createKubernetesApiProxyHttpsFactory(\n    origin: string,\n    proxyUrl: string,\n    trust: ProxyHttpsTrust,\n    skipTLSVerify: boolean | undefined,\n    warn: (message: string) => void\n): (budget: HttpOperationBudget) => ProxyHttpsExchange {\n    const route = selectHttpsProxy(origin, proxyUrl, {});\n    if (route.kind !== 'proxy' || (skipTLSVerify !== undefined && typeof skipTLSVerify !== 'boolean')) {\n        throw new HttpBudgetError('invalid');\n    }\n    const target = new URL(origin).origin;\n    const snapshot = Object.freeze({ ...trust });\n    const verify = skipTLSVerify !== true;\n    if (!verify) {\n        if (typeof warn !== 'function') {\n            throw new HttpBudgetError('invalid');\n        }\n        warn('Kubernetes API TLS certificate verification explicitly disabled');\n    }\n    return (budget: HttpOperationBudget): ProxyHttpsExchange =>\n        createExchange(target, route.proxyUrl, snapshot, budget, verify);\n}\n\nfunction createExchange(\n    origin: string,\n    proxyUrl: string,\n    trust: ProxyHttpsTrust,\n    budget: HttpOperationBudget,\n    verifyTarget: boolean\n): ProxyHttpsExchange {\n    const route = selectHttpsProxy(origin, proxyUrl, {});\n    if (route.kind !== 'proxy') {\n        throw new HttpBudgetError('invalid');\n    }\n    const target = new URL(origin);\n    const proxy = new URL(route.proxyUrl);\n    const { targetCa, proxyCa } = trust;\n    if ([targetCa, proxyCa].some(ca => ca !== undefined && (typeof ca !== 'string' || !ca.trim())) ||\n        (proxy.protocol !== 'https:' && proxyCa !== undefined)) {\n        throw new HttpBudgetError('invalid');\n    }\n    const { targetClientCertificate, targetClientKey } = trust;\n    if ((targetClientCertificate === undefined) !== (targetClientKey === undefined) ||\n        (targetClientCertificate !== undefined &&\n            (typeof targetClientCertificate !== 'string' || !targetClientCertificate.trim())) ||\n        (targetClientKey !== undefined && (typeof targetClientKey !== 'string' || !targetClientKey.trim()))) {\n        throw new HttpBudgetError('invalid');\n    }\n    if (targetClientCertificate !== undefined && targetClientKey !== undefined) {\n        try {\n            createSecureContext({ cert: targetClientCertificate, key: targetClientKey });\n        } catch {\n            throw new HttpBudgetError('invalid');\n        }\n    }\n    const connectTimeout = budget.phaseTimeout(operationTimeouts.connect);\n    const headersTimeout = budget.phaseTimeout(operationTimeouts.headers);\n    const bodyTimeout = budget.phaseTimeout(operationTimeouts.bodyIdle);\n    let agent: ProxyAgent;\n    try {\n        agent = new ProxyAgent({\n            uri: route.proxyUrl,\n            connections: 1,\n            pipelining: 0,\n            allowH2: false,\n            proxyTunnel: true,\n            connectTimeout,\n            headersTimeout,\n            bodyTimeout,\n            clientFactory: (url: URL, options: object): Client =>\n                new Client(url, { ...options, pipelining: 0, headersTimeout, bodyTimeout }),\n            requestTls: {\n                rejectUnauthorized: verifyTarget,\n                allowH2: false,\n                maxCachedSessions: 0,\n                ca: targetCa,\n                cert: targetClientCertificate,\n                key: targetClientKey,\n                checkServerIdentity: (_hostname: string, certificate: PeerCertificate): Error | undefined =>\n                    checkServerIdentity(identity(target), certificate)\n            },\n            proxyTls: {\n                rejectUnauthorized: true,\n                allowH2: false,\n                maxCachedSessions: 0,\n                ca: proxyCa,\n                checkServerIdentity: (_hostname: string, certificate: PeerCertificate): Error | undefined =>\n                    checkServerIdentity(identity(proxy), certificate)\n            }\n        });\n    } catch {\n        throw new HttpBudgetError('invalid');\n    }\n    let used = false;\n    return Object.freeze({\n        get: async (path: string): Promise<Dispatcher.ResponseData> => {\n            if (used || !path.startsWith('/') || path.startsWith('//') || /[\\s\\\\]/.test(path) ||\n                Array.from(path).some(character => character.charCodeAt(0) < 32 || character.charCodeAt(0) === 127)) {\n                throw new HttpBudgetError('invalid');\n            }\n            budget.remainingMs();\n            used = true;\n            return agent.request({ origin: target.origin, path, method: 'GET', idempotent: false, signal: budget.signal });\n        },\n        close: async (): Promise<void> => { await agent.close(); },\n        destroy: async (): Promise<void> => { await agent.destroy(); }\n    });\n}\n".encode('utf-8')
            candidate_test="// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\n\nimport { strict as assert } from 'node:assert';\nimport { execFileSync } from 'node:child_process';\nimport { channel } from 'node:diagnostics_channel';\nimport { appendFileSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';\nimport { createServer as createHttpServer, IncomingMessage } from 'node:http';\nimport { createServer as createHttpsServer } from 'node:https';\nimport { AddressInfo, connect, createServer as createTcpServer, Socket } from 'node:net';\nimport { tmpdir } from 'node:os';\nimport { join } from 'node:path';\nimport { performance } from 'node:perf_hooks';\nimport { setTimeout as delay } from 'node:timers/promises';\nimport { Duplex } from 'node:stream';\nimport { TLSSocket } from 'node:tls';\nimport { describe, it } from 'mocha';\nimport { buildConnector, Client } from 'undici';\n\nimport { BoundedJsonBody } from '../../common/httpBoundedJson';\nimport { createDirectHttpsClient } from '../../common/httpDirectHttps';\nimport { HttpOperationBudget } from '../../common/httpOperationBudget';\nimport { ownedJsonExchangeGet, ownedJsonGet } from '../../common/httpOwnedJsonGet';\nimport { TransportResourceGate } from '../../common/httpResourceGate';\nimport { createKubernetesApiProxyHttpsFactory, createProxyHttpsExchange, ProxyHttpsTrust } from '../../common/httpProxyHttps';\n\nconst authorization = 'Basic ' + Buffer.from('fixture:synthetic-secret').toString('base64');\n\ninterface Fixture {\n    origin: string;\n    proxy: string;\n    targetCa: string;\n    proxyCa: string;\n    connectHeaders: () => (string | undefined)[];\n    targets: () => (string | undefined)[];\n    clientCertificate?: string;\n    clientKey?: string;\n    otherCertificate?: string;\n    otherKey?: string;\n    targetIdentities: () => string[];\n    proxyIdentities: () => string[];\n}\n\nasync function fixture(\n    secureProxy: boolean, rejectConnect: boolean, wrongTargetName: boolean,\n    test: (fixture: Fixture) => Promise<void>,\n    bodyMode: 'normal' | 'oversized' | 'stall' | 'encoding' = 'normal',\n    onConnect?: () => void,\n    mutual = false\n): Promise<void> {\n    const dir = mkdtempSync(join(tmpdir(), 'nni-proxy-connect-'));\n    const sockets = new Set<Duplex>();\n    function track(socket: Duplex): void {\n        sockets.add(socket);\n        socket.on('error', () => {});\n        socket.once('close', () => sockets.delete(socket));\n    }\n    try {\n        function pair(name: string, san: string): { cert: string; key: string } {\n            const key = join(dir, name + '.key.pem');\n            const cert = join(dir, name + '.cert.pem');\n            execFileSync('/usr/bin/openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes',\n                '-days', '2', '-subj', '/CN=' + name, '-addext', 'subjectAltName=' + san,\n                '-keyout', key, '-out', cert], { timeout: 10000, stdio: 'pipe' });\n            return { cert: readFileSync(cert, 'utf8'), key: readFileSync(key, 'utf8') };\n        }\n        const targetPair = pair('target', wrongTargetName ? 'DNS:localhost' : 'IP:127.0.0.1');\n        const proxyPair = pair('proxy', 'DNS:localhost');\n        const clientPair = mutual ? pair('fixture-client', 'DNS:fixture-client') : undefined;\n        const otherPair = mutual ? pair('other-client', 'DNS:other-client') : undefined;\n        const targetIdentities: string[] = [];\n        const proxyIdentities: string[] = [];\n        const targetHeaders: (string | undefined)[] = [];\n        const proxyHeaders: (string | undefined)[] = [];\n        const target = createHttpsServer({\n            ...targetPair, requestCert: mutual, rejectUnauthorized: true, ca: clientPair?.cert\n        }, (req, res) => {\n            if (mutual) {\n                const socket = req.socket as TLSSocket;\n                assert.equal(socket.authorized, true);\n                targetIdentities.push(String(socket.getPeerCertificate().subject.CN));\n            }\n            targetHeaders.push(req.headers['proxy-authorization']);\n            assert.equal(req.method, 'GET');\n            assert.equal(req.url, '/resource');\n            if (bodyMode === 'stall') {\n                res.write('{\"ok\":');\n            } else if (bodyMode === 'oversized') {\n                res.end(JSON.stringify({ value: 'x'.repeat(64) }));\n            } else if (bodyMode === 'encoding') {\n                res.setHeader('content-encoding', 'gzip');\n                res.end('not-decoded');\n            } else {\n                res.end('{\"ok\":true}');\n            }\n        });\n        target.on('connection', (socket: Socket) => track(socket));\n        await new Promise<void>(resolve => target.listen(0, '127.0.0.1', resolve));\n        const port = (target.address() as AddressInfo).port;\n        const proxy = secureProxy ? createHttpsServer({\n            ...proxyPair, requestCert: mutual, rejectUnauthorized: false, ca: clientPair?.cert\n        }) : createHttpServer();\n        if (secureProxy && mutual) {\n            proxy.on('secureConnection', (socket: TLSSocket) => {\n                proxyIdentities.push(socket.getPeerCertificate().subject?.CN ?\n                    String(socket.getPeerCertificate().subject.CN) : '');\n            });\n        }\n        proxy.on('connection', (socket: Socket) => track(socket));\n        proxy.on('connect', (req: IncomingMessage, downstream: Duplex, head: Buffer) => {\n            track(downstream);\n            proxyHeaders.push(req.headers['proxy-authorization']);\n            if (onConnect !== undefined) {\n                onConnect();\n                return;\n            }\n            if (rejectConnect || req.url !== '127.0.0.1:' + port || req.headers['proxy-authorization'] !== authorization) {\n                downstream.end('HTTP/1.1 407 Proxy Authentication Required\\r\\nContent-Length: 0\\r\\nConnection: close\\r\\n\\r\\n');\n                return;\n            }\n            const upstream = connect(port, '127.0.0.1');\n            track(upstream);\n            upstream.once('connect', () => {\n                downstream.write('HTTP/1.1 200 Connection Established\\r\\n\\r\\n');\n                if (head.length) {\n                    upstream.write(head);\n                }\n                downstream.pipe(upstream);\n                upstream.pipe(downstream);\n            });\n            downstream.once('close', () => upstream.destroy());\n            upstream.once('close', () => downstream.destroy());\n        });\n        try {\n            await new Promise<void>(resolve => proxy.listen(0, '127.0.0.1', resolve));\n            const proxyPort = (proxy.address() as AddressInfo).port;\n            await test({\n                origin: 'https://127.0.0.1:' + port,\n                proxy: (secureProxy ? 'https://fixture:synthetic-secret@localhost:' :\n                    'http://fixture:synthetic-secret@127.0.0.1:') + proxyPort,\n                targetCa: targetPair.cert, proxyCa: proxyPair.cert,\n                connectHeaders: () => [...proxyHeaders], targets: () => [...targetHeaders],\n                clientCertificate: clientPair?.cert, clientKey: clientPair?.key,\n                otherCertificate: otherPair?.cert, otherKey: otherPair?.key,\n                targetIdentities: () => [...targetIdentities], proxyIdentities: () => [...proxyIdentities]\n            });\n        } finally {\n            for (const socket of sockets) {\n                socket.destroy();\n            }\n            await Promise.all([\n                new Promise<void>(resolve => proxy.close(() => resolve())),\n                new Promise<void>(resolve => target.close(() => resolve()))\n            ]);\n        }\n    } finally {\n        rmSync(dir, { recursive: true, force: true });\n    }\n}\n\nasync function attempt(f: Fixture, trust: ProxyHttpsTrust, success: boolean): Promise<void> {\n    const budget = new HttpOperationBudget(2000);\n    const exchange = createProxyHttpsExchange(f.origin, f.proxy, trust, budget);\n    const body = new BoundedJsonBody(32);\n    try {\n        if (success) {\n            const response = await exchange.get('/resource');\n            assert.equal(response.statusCode, 200);\n            for await (const chunk of response.body) {\n                body.append(chunk as Uint8Array);\n            }\n            assert.deepEqual(body.finishJson(), { ok: true });\n            await assert.rejects(exchange.get('/resource'), { code: 'invalid' });\n            await exchange.close();\n        } else {\n            await assert.rejects(exchange.get('/resource'));\n        }\n    } finally {\n        body.dispose();\n        budget.close();\n        await exchange.destroy();\n    }\n}\n\ndescribe('HTTP verified proxy CONNECT', () => {\n    it('tunnels through an HTTP proxy with credentials only on CONNECT', async () => {\n        await fixture(false, false, false, async f => {\n            await attempt(f, { targetCa: f.targetCa }, true);\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), [undefined]);\n        });\n    });\n\n    it('verifies independent HTTPS proxy and target certificates', async () => {\n        await fixture(true, false, false, async f => {\n            await attempt(f, { targetCa: f.targetCa, proxyCa: f.proxyCa }, true);\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), [undefined]);\n        });\n    });\n\n    it('rejects an untrusted HTTPS proxy before CONNECT or target dispatch', async () => {\n        await fixture(true, false, false, async f => {\n            await attempt(f, { targetCa: f.targetCa, proxyCa: f.targetCa }, false);\n            assert.deepEqual(f.connectHeaders(), []);\n            assert.deepEqual(f.targets(), []);\n        });\n    });\n\n    it('rejects an untrusted target despite a verified HTTPS proxy', async () => {\n        await fixture(true, false, false, async f => {\n            await attempt(f, { targetCa: f.proxyCa, proxyCa: f.proxyCa }, false);\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), []);\n        });\n    });\n\n    it('rejects a trusted target certificate with the wrong identity', async () => {\n        await fixture(false, false, true, async f => {\n            await attempt(f, { targetCa: f.targetCa }, false);\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), []);\n        });\n    });\n\n    it('does not fall back to direct dispatch after a CONNECT rejection', async () => {\n        await fixture(false, true, false, async f => {\n            await attempt(f, { targetCa: f.targetCa }, false);\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), []);\n        });\n    });\n\n    it('rejects invalid destination and proxy trust before construction', () => {\n        const budget = new HttpOperationBudget(1000);\n        try {\n            assert.throws(() => createProxyHttpsExchange('http://localhost', 'http://localhost:8080', {}, budget),\n                { code: 'invalid' });\n            assert.throws(() => createProxyHttpsExchange('https://localhost', 'socks5://localhost:8080', {}, budget),\n                { code: 'invalid' });\n            assert.throws(() => createProxyHttpsExchange('https://localhost', 'http://localhost:8080',\n                { proxyCa: 'synthetic-secret' }, budget), { code: 'invalid' });\n            assert.throws(() => createProxyHttpsExchange('https://localhost', 'https://localhost:8080',\n                { targetCa: '' }, budget), { code: 'invalid' });\n        } finally {\n            budget.close();\n        }\n    });\n});\n\nfunction resources(): TransportResourceGate {\n    return new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });\n}\n\nfunction empty(gate: TransportResourceGate): void {\n    assert.equal(gate.snapshot().reserved.exchanges, 0);\n    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 0);\n    assert.equal(gate.snapshot().waiting, 0);\n}\n\ndescribe('HTTP owned proxy JSON GET', () => {\n    it('holds the reservation through actual HTTPS proxy exchange cleanup', async () => {\n        await fixture(true, false, false, async f => {\n            const gate = resources();\n            const budget = new HttpOperationBudget(2000);\n            let closeCount = 0;\n            try {\n                const result = await ownedJsonExchangeGet(gate, budget, () => {\n                    assert.equal(gate.snapshot().reserved.exchanges, 1);\n                    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);\n                    const exchange = createProxyHttpsExchange(f.origin, f.proxy,\n                        { targetCa: f.targetCa, proxyCa: f.proxyCa }, budget);\n                    return {\n                        get: exchange.get,\n                        destroy: exchange.destroy,\n                        close: async (): Promise<void> => {\n                            assert.equal(gate.snapshot().reserved.exchanges, 1);\n                            await exchange.close();\n                            assert.equal(gate.snapshot().reserved.exchanges, 1);\n                            closeCount++;\n                        }\n                    };\n                }, '/resource', 32, 1000);\n                assert.deepEqual(result, { statusCode: 200, value: { ok: true } });\n                assert.equal(closeCount, 1);\n                assert.deepEqual(f.connectHeaders(), [authorization]);\n                assert.deepEqual(f.targets(), [undefined]);\n                empty(gate);\n            } finally {\n                budget.close();\n            }\n        });\n    });\n\n    it('sanitizes CONNECT rejection and releases the reservation without fallback', async () => {\n        await fixture(false, true, false, async f => {\n            const gate = resources();\n            const budget = new HttpOperationBudget(2000);\n            try {\n                await assert.rejects(ownedJsonExchangeGet(gate, budget,\n                    () => createProxyHttpsExchange(f.origin, f.proxy, { targetCa: f.targetCa }, budget),\n                    '/resource', 32, 1000), { primary: 'operation-failed', failedOwners: 0 });\n                assert.deepEqual(f.connectHeaders(), [authorization]);\n                assert.deepEqual(f.targets(), []);\n                empty(gate);\n            } finally {\n                budget.close();\n            }\n        });\n    });\n\n    it('bounds actual tunneled response bytes and destroys the exchange', async () => {\n        await fixture(false, false, false, async f => {\n            const gate = resources();\n            const budget = new HttpOperationBudget(2000);\n            try {\n                await assert.rejects(ownedJsonExchangeGet(gate, budget,\n                    () => createProxyHttpsExchange(f.origin, f.proxy, { targetCa: f.targetCa }, budget),\n                    '/resource', 32, 1000), { primary: 'body-limit', failedOwners: 0 });\n                assert.deepEqual(f.targets(), [undefined]);\n                empty(gate);\n            } finally {\n                budget.close();\n            }\n        }, 'oversized');\n    });\n\n    it('disposes an unsupported encoding before tunneled response handoff', async () => {\n        await fixture(false, false, false, async f => {\n            const gate = resources();\n            const budget = new HttpOperationBudget(2000);\n            try {\n                await assert.rejects(ownedJsonExchangeGet(gate, budget,\n                    () => createProxyHttpsExchange(f.origin, f.proxy, { targetCa: f.targetCa }, budget),\n                    '/resource', 32, 1000), { primary: 'operation-failed', failedOwners: 0 });\n                assert.deepEqual(f.targets(), [undefined]);\n                empty(gate);\n            } finally {\n                budget.close();\n            }\n        }, 'encoding');\n    });\n\n    it('cancels while CONNECT is waiting for its response without leaking a permit', async () => {\n        const caller = new AbortController();\n        await fixture(false, false, false, async f => {\n            const gate = resources();\n            const budget = new HttpOperationBudget(2000, undefined, caller.signal);\n            try {\n                await assert.rejects(ownedJsonExchangeGet(gate, budget,\n                    () => createProxyHttpsExchange(f.origin, f.proxy, { targetCa: f.targetCa }, budget),\n                    '/resource', 32, 1000), { primary: 'cancelled', failedOwners: 0 });\n                assert.deepEqual(f.connectHeaders(), [authorization]);\n                assert.deepEqual(f.targets(), []);\n                empty(gate);\n            } finally {\n                budget.close();\n            }\n        }, 'normal', () => caller.abort('synthetic-secret'));\n    });\n\n    it('aborts an unfinished tunneled body at the operation deadline', async () => {\n        await fixture(false, false, false, async f => {\n            const gate = resources();\n            const budget = new HttpOperationBudget(750);\n            try {\n                await assert.rejects(ownedJsonExchangeGet(gate, budget,\n                    () => createProxyHttpsExchange(f.origin, f.proxy, { targetCa: f.targetCa }, budget),\n                    '/resource', 32, 1000), { primary: 'deadline', failedOwners: 0 });\n                assert.deepEqual(f.targets(), [undefined]);\n                empty(gate);\n            } finally {\n                budget.close();\n            }\n        }, 'stall');\n    });\n\n    it('cancels a queued proxy exchange before factory construction', async () => {\n        const gate = resources();\n        const hold = await gate.acquire({ exchanges: 1 });\n        const caller = new AbortController();\n        const budget = new HttpOperationBudget(2000, undefined, caller.signal);\n        let created = 0;\n        try {\n            const waiting = assert.rejects(ownedJsonExchangeGet(gate, budget, () => {\n                created++;\n                throw new Error('unexpected factory');\n            }, '/resource', 32, 1000), { primary: 'cancelled', failedOwners: 0 });\n            assert.equal(gate.snapshot().waiting, 1);\n            caller.abort();\n            await waiting;\n            assert.equal(created, 0);\n            assert.equal(gate.snapshot().reserved.exchanges, 1);\n        } finally {\n            hold.release();\n            budget.close();\n        }\n        empty(gate);\n    });\n});\n\nasync function mutualAttempt(f: Fixture, trust: ProxyHttpsTrust, success: boolean): Promise<void> {\n    const gate = resources();\n    const budget = new HttpOperationBudget(2000);\n    try {\n        const pending = ownedJsonExchangeGet(gate, budget,\n            () => createProxyHttpsExchange(f.origin, f.proxy, trust, budget), '/resource', 32, 1000);\n        if (success) {\n            assert.deepEqual(await pending, { statusCode: 200, value: { ok: true } });\n        } else {\n            await assert.rejects(pending, { primary: 'operation-failed', failedOwners: 0 });\n        }\n        empty(gate);\n    } finally {\n        budget.close();\n    }\n}\n\ndescribe('HTTP destination mutual TLS through CONNECT', () => {\n    it('authenticates the destination through HTTP CONNECT with the paired client certificate', async () => {\n        await fixture(false, false, false, async f => {\n            await mutualAttempt(f, {\n                targetCa: f.targetCa, targetClientCertificate: f.clientCertificate, targetClientKey: f.clientKey\n            }, true);\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), [undefined]);\n            assert.deepEqual(f.targetIdentities(), ['fixture-client']);\n        }, 'normal', undefined, true);\n    });\n\n    it('confines the destination client certificate to destination TLS even if the HTTPS proxy requests one', async () => {\n        await fixture(true, false, false, async f => {\n            await mutualAttempt(f, {\n                targetCa: f.targetCa, proxyCa: f.proxyCa,\n                targetClientCertificate: f.clientCertificate, targetClientKey: f.clientKey\n            }, true);\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), [undefined]);\n            assert.deepEqual(f.targetIdentities(), ['fixture-client']);\n            assert.deepEqual(f.proxyIdentities(), ['']);\n        }, 'normal', undefined, true);\n    });\n\n    it('rejects a missing destination client certificate without HTTP dispatch', async () => {\n        await fixture(false, false, false, async f => {\n            await mutualAttempt(f, { targetCa: f.targetCa }, false);\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), []);\n        }, 'normal', undefined, true);\n    });\n\n    it('rejects an untrusted destination client certificate without HTTP dispatch', async () => {\n        await fixture(false, false, false, async f => {\n            await mutualAttempt(f, {\n                targetCa: f.targetCa, targetClientCertificate: f.otherCertificate, targetClientKey: f.otherKey\n            }, false);\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), []);\n        }, 'normal', undefined, true);\n    });\n\n    it('does not waive destination trust when valid client credentials are supplied', async () => {\n        await fixture(true, false, false, async f => {\n            await mutualAttempt(f, {\n                targetCa: f.proxyCa, proxyCa: f.proxyCa,\n                targetClientCertificate: f.clientCertificate, targetClientKey: f.clientKey\n            }, false);\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), []);\n            assert.deepEqual(f.proxyIdentities(), ['']);\n        }, 'normal', undefined, true);\n    });\n\n    it('rejects mismatched and malformed client credential pairs before proxy construction', async () => {\n        await fixture(false, false, false, async f => {\n            const budget = new HttpOperationBudget(2000);\n            try {\n                for (const trust of [\n                    { targetClientCertificate: f.clientCertificate, targetClientKey: f.otherKey },\n                    { targetClientCertificate: 'synthetic-secret' },\n                    { targetClientKey: 'synthetic-secret' },\n                    { targetClientCertificate: 'synthetic-secret', targetClientKey: 'synthetic-secret' },\n                    { targetClientCertificate: '', targetClientKey: '' }\n                ]) {\n                    assert.throws(() => createProxyHttpsExchange(f.origin, f.proxy, trust, budget),\n                        (error: unknown) => error instanceof Error && (error as { code?: string }).code === 'invalid' &&\n                            !error.message.includes('synthetic-secret') && error.cause === undefined);\n                }\n                assert.deepEqual(f.connectHeaders(), []);\n                assert.deepEqual(f.targets(), []);\n            } finally {\n                budget.close();\n            }\n        }, 'normal', undefined, true);\n    });\n});\n\nasync function scopedAttempt(\n    factory: ReturnType<typeof createKubernetesApiProxyHttpsFactory>, success: boolean\n): Promise<void> {\n    const gate = resources();\n    const budget = new HttpOperationBudget(2000);\n    try {\n        const pending = ownedJsonExchangeGet(gate, budget, () => factory(budget), '/resource', 32, 1000);\n        if (success) {\n            assert.deepEqual(await pending, { statusCode: 200, value: { ok: true } });\n        } else {\n            await assert.rejects(pending, { primary: 'operation-failed', failedOwners: 0 });\n        }\n        empty(gate);\n    } finally {\n        budget.close();\n    }\n}\n\ndescribe('HTTP scoped Kubernetes API TLS through CONNECT', () => {\n    it('requires verified destination TLS by default', async () => {\n        await fixture(true, false, false, async f => {\n            const warnings: string[] = [];\n            const trust = { targetCa: f.targetCa, proxyCa: f.proxyCa };\n            const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, trust, undefined, m => warnings.push(m));\n            await scopedAttempt(factory, true);\n            const rejected = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, { ...trust, targetCa: f.proxyCa }, false,\n                m => warnings.push(m));\n            await scopedAttempt(rejected, false);\n            assert.deepEqual(warnings, []);\n            assert.deepEqual(f.connectHeaders(), [authorization, authorization]);\n            assert.deepEqual(f.targets(), [undefined]);\n        });\n    });\n\n    it('allows an explicit wrong-identity target exception only for its bound factory', async () => {\n        await fixture(true, false, true, async f => {\n            const warnings: string[] = [];\n            const trust = { targetCa: f.targetCa, proxyCa: f.proxyCa };\n            const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, trust, true, m => warnings.push(m));\n            await scopedAttempt(factory, true);\n            await scopedAttempt(factory, true);\n            await mutualAttempt(f, trust, false);\n            assert.deepEqual(warnings, ['Kubernetes API TLS certificate verification explicitly disabled']);\n            assert.deepEqual(f.connectHeaders(), [authorization, authorization, authorization]);\n            assert.deepEqual(f.targets(), [undefined, undefined]);\n        });\n    });\n\n    it('does not waive HTTPS proxy trust or fall back to the destination', async () => {\n        await fixture(true, false, false, async f => {\n            const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy,\n                { targetCa: f.targetCa, proxyCa: f.targetCa }, true, () => {});\n            await scopedAttempt(factory, false);\n            assert.deepEqual(f.connectHeaders(), []);\n            assert.deepEqual(f.targets(), []);\n        });\n    });\n\n    it('preserves destination mutual TLS and withholds its credentials from the proxy', async () => {\n        await fixture(true, false, false, async f => {\n            const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, {\n                targetCa: f.proxyCa, proxyCa: f.proxyCa,\n                targetClientCertificate: f.clientCertificate, targetClientKey: f.clientKey\n            }, true, () => {});\n            await scopedAttempt(factory, true);\n            assert.deepEqual(f.targetIdentities(), ['fixture-client']);\n            assert.deepEqual(f.proxyIdentities(), ['']);\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), [undefined]);\n        }, 'normal', undefined, true);\n    });\n\n    it('snapshots trust and keeps independent verified factories isolated', async () => {\n        await fixture(true, false, false, async f => {\n            const trust = { targetCa: f.proxyCa, proxyCa: f.proxyCa };\n            const exception = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, trust, true, () => {});\n            const verified = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, trust, false, () => {});\n            trust.proxyCa = f.targetCa;\n            await scopedAttempt(exception, true);\n            await scopedAttempt(verified, false);\n            assert.deepEqual(f.connectHeaders(), [authorization, authorization]);\n            assert.deepEqual(f.targets(), [undefined]);\n        });\n    });\n\n    it('rejects nonboolean opt-in and invalid configuration before warning', async () => {\n        await fixture(false, false, false, async f => {\n            const warnings: string[] = [];\n            for (const [origin, proxy, skip] of [\n                [f.origin, f.proxy, 'true' as unknown as boolean],\n                [f.origin + '/resource', f.proxy, true],\n                [f.origin, 'ftp://localhost:21', true]\n            ] as const) {\n                assert.throws(() => createKubernetesApiProxyHttpsFactory(origin, proxy, {}, skip, m => warnings.push(m)),\n                    { code: 'invalid' });\n            }\n            assert.deepEqual(warnings, []);\n            assert.deepEqual(f.connectHeaders(), []);\n            assert.deepEqual(f.targets(), []);\n        });\n    });\n\n    it('cancels a waiting CONNECT and releases ownership without direct fallback', async () => {\n        const caller = new AbortController();\n        await fixture(false, false, false, async f => {\n            const gate = resources();\n            const budget = new HttpOperationBudget(2000, undefined, caller.signal);\n            const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, {}, true, () => {});\n            try {\n                await assert.rejects(ownedJsonExchangeGet(gate, budget, () => factory(budget), '/resource', 32, 1000),\n                    { primary: 'cancelled', failedOwners: 0 });\n                assert.deepEqual(f.connectHeaders(), [authorization]);\n                assert.deepEqual(f.targets(), []);\n                empty(gate);\n            } finally {\n                budget.close();\n            }\n        }, 'normal', () => caller.abort('synthetic-secret'));\n    });\n});\n\ninterface PhaseObservationMessage {\n    request?: { origin?: string; method?: string; path?: string };\n    connectParams?: { host?: string; protocol?: string; path?: string };\n    response?: { statusCode?: number };\n    chunk?: Uint8Array;\n}\n\n// Diagnostic only: this process-global observer is not a production phase\n// adapter. Unique loopback endpoints isolate these sequential fixtures;\n// matching host/port alone does not establish ownership under concurrency.\nasync function observePhases(\n    f: Fixture, label: string, operation: () => Promise<void>\n): Promise<string[]> {\n    const target = new URL(f.origin);\n    const proxy = new URL(f.proxy);\n    const events: string[] = [];\n    const known = new Map<object, string>();\n    const subscriptions: Array<{ name: string; handler: (message: unknown) => void }> = [];\n    function subscribe(name: string, handler: (message: unknown) => void): void {\n        channel(name).subscribe(handler);\n        subscriptions.push({ name, handler });\n    }\n    const requestEvents = [\n        ['undici:request:create', 'create'], ['undici:client:sendHeaders', 'send'],\n        ['undici:request:headers', 'headers'], ['undici:request:bodyChunkReceived', 'body'],\n        ['undici:request:trailers', 'end'], ['undici:request:error', 'error']\n    ];\n    try {\n        for (const [name, event] of requestEvents) {\n            subscribe(name, message => {\n                const m = message as PhaseObservationMessage;\n                const r = m.request;\n                if (!r) {\n                    return;\n                }\n                if (event === 'create') {\n                    if (r.origin === target.origin && r.method === 'GET' && r.path === '/resource') {\n                        known.set(r, 'target');\n                    } else if (r.origin === proxy.origin && r.method === 'CONNECT' && r.path === target.host) {\n                        known.set(r, 'proxy');\n                    }\n                }\n                const role = known.get(r);\n                if (!role) {\n                    return;\n                }\n                if (event === 'body') {\n                    if (m.chunk && m.chunk.byteLength > 0) {\n                        events.push(role + ':body');\n                    }\n                } else if (event === 'headers') {\n                    events.push(role + ':headers:' + String(m.response?.statusCode));\n                } else {\n                    events.push(role + ':' + event);\n                }\n            });\n        }\n        for (const [name, event] of [\n            ['undici:client:beforeConnect', 'before'], ['undici:client:connected', 'connected'],\n            ['undici:client:connectError', 'connect-error']\n        ]) {\n            subscribe(name, message => {\n                const p = (message as PhaseObservationMessage).connectParams;\n                if (p?.host === target.host && p.protocol === target.protocol) {\n                    events.push('target:' + event);\n                } else if (p?.host === proxy.host && p.protocol === proxy.protocol) {\n                    events.push('proxy:' + event);\n                }\n            });\n        }\n        subscribe('undici:proxy:connected', message => {\n            if ((message as PhaseObservationMessage).connectParams?.path === target.host) {\n                events.push('proxy:tunnel');\n            }\n        });\n        await operation();\n    } finally {\n        for (const { name, handler } of subscriptions) {\n            channel(name).unsubscribe(handler);\n        }\n        // Only fixed role/event labels and numeric HTTP statuses; never raw\n        // origins, headers, body bytes, error objects, credentials or sockets.\n        const output = process.env['NNI_PHASE_OBSERVATIONS'];\n        assert.ok(output);\n        appendFileSync(output, JSON.stringify({ label, events }) + '\\n', { encoding: 'utf8' });\n    }\n    return events;\n}\n\nfunction orderedEvents(events: string[], expected: string[]): void {\n    let index = -1;\n    for (const event of expected) {\n        const next = events.indexOf(event, index + 1);\n        assert.ok(next > index, JSON.stringify({ events, expected }));\n        index = next;\n    }\n}\n\nfunction noTargetHttp(events: string[]): void {\n    assert.ok(!events.some(e => e === 'target:send' || e.startsWith('target:headers:') ||\n        e === 'target:body' || e === 'target:end' || e === 'target:connected'));\n    assert.ok(events.includes('target:error'));\n}\n\nasync function directObserved(f: Fixture, trusted: boolean): Promise<void> {\n    const gate = resources();\n    const budget = new HttpOperationBudget(2000);\n    try {\n        const operation = ownedJsonGet(gate, budget, () =>\n            createDirectHttpsClient(f.origin, { ca: trusted ? f.targetCa : f.proxyCa }, budget),\n            '/resource', 32, 1000);\n        if (trusted) {\n            assert.deepEqual(await operation, { statusCode: 200, value: { ok: true } });\n        } else {\n            await assert.rejects(operation, { primary: 'operation-failed', failedOwners: 0 });\n        }\n        empty(gate);\n    } finally {\n        budget.close();\n    }\n}\n\nconst targetSequence = ['target:create', 'target:before', 'target:connected', 'target:send',\n    'target:headers:200', 'target:body', 'target:end'];\nconst tunnelSequence = ['target:create', 'target:before', 'proxy:create', 'proxy:before', 'proxy:connected',\n    'proxy:send', 'proxy:headers:200', 'proxy:end', 'proxy:tunnel'];\n\ndescribe('HTTP actual Undici phase event characterization', () => {\n    it('observes direct verified TLS before target headers and positive body progress', async () => {\n        await fixture(false, false, false, async f => {\n            const events = await observePhases(f, 'direct-success', () => directObserved(f, true));\n            orderedEvents(events, targetSequence);\n            assert.ok(!events.some(e => e.startsWith('proxy:') || e.endsWith(':error')));\n            assert.deepEqual(f.connectHeaders(), []);\n            assert.deepEqual(f.targets(), [undefined]);\n        });\n    });\n\n    it('observes direct TLS rejection without target HTTP dispatch', async () => {\n        await fixture(false, false, false, async f => {\n            const events = await observePhases(f, 'direct-tls-rejected', () => directObserved(f, false));\n            orderedEvents(events, ['target:create', 'target:before', 'target:connect-error', 'target:error']);\n            noTargetHttp(events);\n            assert.deepEqual(f.connectHeaders(), []);\n            assert.deepEqual(f.targets(), []);\n        });\n    });\n\n    it('separates HTTP CONNECT completion from destination TLS and target response', async () => {\n        await fixture(false, false, false, async f => {\n            const events = await observePhases(f, 'http-proxy-success', () =>\n                mutualAttempt(f, { targetCa: f.targetCa }, true));\n            orderedEvents(events, [...tunnelSequence, ...targetSequence.slice(2)]);\n            assert.ok(!events.some(e => e.endsWith(':error')));\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), [undefined]);\n        });\n    });\n\n    it('separates HTTPS proxy TLS from destination TLS and target response', async () => {\n        await fixture(true, false, false, async f => {\n            const events = await observePhases(f, 'https-proxy-success', () =>\n                mutualAttempt(f, { targetCa: f.targetCa, proxyCa: f.proxyCa }, true));\n            orderedEvents(events, [...tunnelSequence, ...targetSequence.slice(2)]);\n            assert.ok(!events.some(e => e.endsWith(':error')));\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), [undefined]);\n        });\n    });\n\n    it('observes failed destination TLS after successful CONNECT without target HTTP dispatch', async () => {\n        await fixture(true, false, false, async f => {\n            const events = await observePhases(f, 'destination-tls-rejected', () =>\n                mutualAttempt(f, { targetCa: f.proxyCa, proxyCa: f.proxyCa }, false));\n            orderedEvents(events, [...tunnelSequence, 'target:connect-error', 'target:error']);\n            noTargetHttp(events);\n            assert.deepEqual(f.connectHeaders(), [authorization]);\n            assert.deepEqual(f.targets(), []);\n        });\n    });\n\n    it('observes failed HTTPS proxy TLS without tunnel or target dispatch', async () => {\n        await fixture(true, false, false, async f => {\n            const events = await observePhases(f, 'proxy-tls-rejected', () =>\n                mutualAttempt(f, { targetCa: f.targetCa, proxyCa: f.targetCa }, false));\n            orderedEvents(events, ['target:create', 'target:before', 'proxy:create', 'proxy:before',\n                'proxy:connect-error', 'proxy:error', 'target:connect-error', 'target:error']);\n            noTargetHttp(events);\n            assert.ok(!events.includes('proxy:tunnel') && !events.includes('proxy:send'));\n            assert.deepEqual(f.connectHeaders(), []);\n            assert.deepEqual(f.targets(), []);\n        });\n    });\n});\n\ntype PendingTlsMode = 'published-cancel' | 'stock-cancel' | 'published-deadline';\n\n/** A silent TCP peer receives a TLS ClientHello, never replies and cannot\n * receive a successful HTTPS request. Peer closure is a remote observation,\n * not proof of the exact instant the local socket closed. No raw bytes saved.\n */\nasync function pendingTls(mode: PendingTlsMode): Promise<void> {\n    const caller = new AbortController();\n    const gate = resources();\n    const sockets = new Set<Socket>();\n    let peerCount = 0;\n    let helloAt: number | undefined;\n    let closedAt: number | undefined;\n    let cancelledAt: number | undefined;\n    let helloRecord = false;\n    const start = performance.now();\n    const elapsed = (): number => Math.round((performance.now() - start) * 1000);\n    const server = createTcpServer(socket => {\n        peerCount++;\n        sockets.add(socket);\n        socket.on('error', () => {});\n        socket.once('close', () => { sockets.delete(socket); closedAt = elapsed(); });\n        socket.on('data', chunk => {\n            if (helloAt === undefined && chunk.length > 0) {\n                helloAt = elapsed();\n                helloRecord = chunk[0] === 22;\n                if (mode !== 'published-deadline') {\n                    cancelledAt = elapsed();\n                    caller.abort('synthetic-secret');\n                }\n            }\n        });\n    });\n    await new Promise<void>(resolve => server.listen(0, '127.0.0.1', resolve));\n    const origin = 'https://127.0.0.1:' + (server.address() as AddressInfo).port;\n    const budget = new HttpOperationBudget(mode === 'published-deadline' ? 600 : 1600,\n        undefined, caller.signal);\n    let client: Client | undefined;\n    try {\n        const operation = ownedJsonGet(gate, budget, () => {\n            client = mode === 'stock-cancel' ?\n                new Client(origin, {\n                    pipelining: 0,\n                    allowH2: false,\n                    connect: buildConnector({ allowH2: false, rejectUnauthorized: true,\n                        maxCachedSessions: 0, timeout: budget.phaseTimeout(1600) })\n                }) :\n                createDirectHttpsClient(origin, {}, budget);\n            return client;\n        }, '/resource', 32, 1000);\n        let primary: string | undefined;\n        let failedOwners: number | undefined;\n        try {\n            await operation;\n            assert.fail('silent TLS peer cannot complete HTTPS');\n        } catch (error) {\n            assert.ok(error instanceof Error);\n            assert.ok(!error.message.includes('synthetic-secret'));\n            assert.equal(error.cause, undefined);\n            const classified = error as Error & { primary?: string; failedOwners?: number };\n            primary = classified.primary;\n            failedOwners = classified.failedOwners;\n        }\n        const settledAt = elapsed();\n        const peerOpenAtSettlement = sockets.size !== 0;\n        const reservationAtSettlement = gate.snapshot().reserved.exchanges;\n        assert.equal(primary, mode === 'published-deadline' ? 'deadline' : 'cancelled');\n        assert.equal(peerCount, 1);\n        assert.ok(helloRecord && helloAt !== undefined && helloAt <= settledAt);\n        assert.equal(client?.destroyed, true);\n        assert.ok(failedOwners === 0 || failedOwners === 1);\n        assert.equal(reservationAtSettlement, failedOwners);\n        // Observe an early window, then wait for the bounded native connector\n        // cleanup. Do not induce peer closure until observations are complete.\n        await delay(250);\n        const sampledAt = elapsed();\n        const peerOpenAfter250ms = sockets.size !== 0;\n        const waitEnd = performance.now() + 2600;\n        while (sockets.size !== 0 && performance.now() < waitEnd) {\n            await delay(20);\n        }\n        const observedEndAt = elapsed();\n        const peerClosedBeforeFixtureCleanup = sockets.size === 0;\n        const output = process.env['NNI_PENDING_TLS_OBSERVATIONS'];\n        assert.ok(output);\n        appendFileSync(output, JSON.stringify({\n            label: mode, primary, failedOwners, peerCount, helloRecord,\n            helloAt, cancelledAt: cancelledAt ?? null, settledAt, sampledAt,\n            peerOpenAtSettlement, peerOpenAfter250ms, reservationAtSettlement,\n            closedAt: closedAt ?? null, observedEndAt, peerClosedBeforeFixtureCleanup\n        }) + '\\n', { encoding: 'utf8' });\n        // Do not presuppose a close-vs-settlement order, or count an externally\n        // induced cleanup as native quiescence. Review the observation.\n        if (failedOwners === 0) {\n            empty(gate);\n        }\n    } finally {\n        budget.close();\n        await client?.destroy();\n        for (const socket of sockets) {\n            socket.destroy();\n        }\n        await new Promise<void>((resolve, reject) =>\n            server.close(error => error ? reject(error) : resolve()));\n    }\n}\n\ndescribe('HTTP pending direct TLS ownership characterization', () => {\n    it('observes caller cancellation while the published direct TLS connector is still handshaking', async () => { await pendingTls('published-cancel'); });\n    it('observes caller cancellation with a stock Undici connector returning its socket', async () => { await pendingTls('stock-cancel'); });\n    it('observes absolute deadline while the published direct TLS connector is still handshaking', async () => { await pendingTls('published-deadline'); });\n});\n".encode('utf-8')
            direct_candidate_source="// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\n\nimport { isIP, Socket } from 'node:net';\nimport { checkServerIdentity, createSecureContext, PeerCertificate } from 'node:tls';\nimport { Client, buildConnector } from 'undici';\n\nimport { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';\n\nexport interface DirectHttpsTrust {\n    readonly ca?: string;\n    readonly serverName?: string;\n    readonly clientCertificate?: string;\n    readonly clientKey?: string;\n}\n\ninterface DirectDispatcherCleanup {\n    close(): Promise<void>;\n    destroy(): Promise<void>;\n}\n\n/** Per-client native socket ownership. The pinned connector returns a Socket\n * at runtime despite its public void declaration. Only a local close event\n * (or an already closed socket) proves closure; destroyed is not enough.\n */\nexport class DirectHttpsSocketOwner {\n    private readonly sockets = new Map<Socket, Promise<void>>();\n    private sealed = false;\n    private unproven = false;\n\n    public get pendingSockets(): number {\n        return this.sockets.size;\n    }\n\n    public connect(create: () => unknown): Socket {\n        if (this.sealed) {\n            throw new HttpBudgetError('invalid');\n        }\n        let result: unknown;\n        try {\n            result = create();\n        } catch {\n            this.unproven = true;\n            throw new HttpBudgetError('invalid');\n        }\n        if (!(result instanceof Socket) || this.sockets.has(result)) {\n            this.unproven = true;\n            throw new HttpBudgetError('invalid');\n        }\n        const socket = result;\n        if (!socket.closed) {\n            const closed = new Promise<void>(resolve => {\n                socket.once('close', () => {\n                    this.sockets.delete(socket);\n                    resolve();\n                });\n            });\n            this.sockets.set(socket, closed);\n        }\n        return socket;\n    }\n\n    /** The caller supplies the existing bounded response teardown deadline. */\n    public async finish(dispatcher: DirectDispatcherCleanup, abort: boolean): Promise<void> {\n        this.sealed = true;\n        const pending = [...this.sockets.entries()];\n        const transport = Promise.resolve().then(async (): Promise<void> => {\n            if (abort) {\n                await dispatcher.destroy();\n            } else {\n                await dispatcher.close();\n            }\n        });\n        const connections = Promise.resolve().then(async (): Promise<void> => {\n            let failed = false;\n            if (abort) {\n                for (const [socket] of pending) {\n                    if (!socket.destroyed) {\n                        try {\n                            socket.destroy(new HttpBudgetError('cancelled'));\n                        } catch {\n                            failed = true;\n                        }\n                    }\n                }\n            }\n            await Promise.all(pending.map(([, closed]) => closed));\n            if (failed) {\n                throw new HttpBudgetError('invalid');\n            }\n        });\n        const settled = await Promise.allSettled([transport, connections]);\n        if (this.unproven || this.sockets.size !== 0 || settled.some(result => result.status === 'rejected')) {\n            throw new HttpBudgetError('invalid');\n        }\n    }\n}\n\nconst directSocketOwners = new WeakMap<Client, DirectHttpsSocketOwner>();\n\n/** Read-only count, without socket, address, credential or error exposure. */\nexport function pendingDirectHttpsSockets(client: Client): number | undefined {\n    return directSocketOwners.get(client)?.pendingSockets;\n}\n\nexport async function finishDirectHttpsClient(client: Client, abort: boolean): Promise<void> {\n    const owner = directSocketOwners.get(client);\n    if (owner) {\n        await owner.finish(client, abort);\n    } else if (abort) {\n        await client.destroy();\n    } else {\n        await client.close();\n    }\n}\n\nfunction dnsName(value: string): boolean {\n    return value.length <= 253 && isIP(value) === 0 &&\n        value.split('.').every(label => /^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$/i.test(label));\n}\n\n/**\n * Dedicated direct verified HTTPS client. The caller must supply a reviewed\n * destination and trust configuration, acquire ownership before construction,\n * and never reuse it across logical operations. Optional paired client TLS\n * credentials belong only to this destination. No proxy selection,\n * insecure API exception, custom caller TLS callbacks or shared dispatcher.\n * Native finite parser/connect timers are a second bound, not a substitute for\n * the absolute operation deadline or explicit phase event integration.\n */\nexport function createDirectHttpsClient(\n    origin: string,\n    trust: DirectHttpsTrust,\n    budget: HttpOperationBudget\n): Client {\n    return createHttpsClient(validatedOrigin(origin), trust, budget, true);\n}\n\nfunction validatedOrigin(origin: string): URL {\n    let url: URL;\n    try {\n        url = new URL(origin);\n    } catch {\n        throw new HttpBudgetError('invalid');\n    }\n    if (url.protocol !== 'https:' || url.username || url.password ||\n        url.pathname !== '/' || url.search || url.hash) {\n        throw new HttpBudgetError('invalid');\n    }\n    return url;\n}\n\n/**\n * Explicit Kubernetes API compatibility exception, bound to one configured\n * HTTPS origin. Instantiate once per reviewed cluster configuration; the\n * adapter must use only for its API requests, never OIDC, Azure or proxy TLS.\n * No insecure fallback or mutable global option. The warning contains no\n * origin, credentials or other configuration values.\n */\nexport function createKubernetesApiHttpsFactory(\n    origin: string,\n    trust: DirectHttpsTrust,\n    skipTLSVerify: boolean | undefined,\n    warn: (message: string) => void\n): (budget: HttpOperationBudget) => Client {\n    const url = validatedOrigin(origin);\n    if (skipTLSVerify !== undefined && typeof skipTLSVerify !== 'boolean') {\n        throw new HttpBudgetError('invalid');\n    }\n    const snapshot = Object.freeze({ ...trust });\n    const verify = skipTLSVerify !== true;\n    if (!verify) {\n        if (typeof warn !== 'function') {\n            throw new HttpBudgetError('invalid');\n        }\n        warn('Kubernetes API TLS certificate verification explicitly disabled');\n    }\n    return (budget: HttpOperationBudget): Client => createHttpsClient(url, snapshot, budget, verify);\n}\n\nfunction createHttpsClient(url: URL, trust: DirectHttpsTrust, budget: HttpOperationBudget, verify: boolean): Client {\n    if ((trust.ca !== undefined && (typeof trust.ca !== 'string' || !trust.ca.trim()))) {\n        throw new HttpBudgetError('invalid');\n    }\n    const host = url.hostname.replace(/^\\[(.+)\\]$/, '$1');\n    const expected = trust.serverName ?? host;\n    if ((trust.serverName !== undefined && !dnsName(trust.serverName)) ||\n        (isIP(expected) === 0 && !dnsName(expected))) {\n        throw new HttpBudgetError('invalid');\n    }\n    const { clientCertificate, clientKey } = trust;\n    if ((clientCertificate === undefined) !== (clientKey === undefined) ||\n        (clientCertificate !== undefined && (typeof clientCertificate !== 'string' || !clientCertificate.trim())) ||\n        (clientKey !== undefined && (typeof clientKey !== 'string' || !clientKey.trim()))) {\n        throw new HttpBudgetError('invalid');\n    }\n    if (clientCertificate !== undefined && clientKey !== undefined) {\n        try {\n            // Validate the pair before constructing any dispatcher; never retain\n            // native TLS parsing errors, which could contain credential details.\n            createSecureContext({ cert: clientCertificate, key: clientKey });\n        } catch {\n            throw new HttpBudgetError('invalid');\n        }\n    }\n    const servername = isIP(expected) === 0 ? expected : undefined;\n    const connector = buildConnector({\n        allowH2: false,\n        maxCachedSessions: 0,\n        timeout: budget.phaseTimeout(operationTimeouts.connect),\n        rejectUnauthorized: verify,\n        ca: trust.ca,\n        cert: clientCertificate,\n        key: clientKey,\n        checkServerIdentity: (_hostname: string, certificate: PeerCertificate): Error | undefined =>\n            checkServerIdentity(expected, certificate)\n    });\n    const owner = new DirectHttpsSocketOwner();\n    const client = new Client(url.origin, {\n        allowH2: false,\n        pipelining: 0,\n        headersTimeout: budget.phaseTimeout(operationTimeouts.headers),\n        bodyTimeout: budget.phaseTimeout(operationTimeouts.bodyIdle),\n        connect: (options: buildConnector.Options, callback: buildConnector.Callback): Socket =>\n            owner.connect(() => connector({ ...options, servername }, callback))\n    });\n    directSocketOwners.set(client, owner);\n    return client;\n}\n".encode('utf-8')
            owned_candidate_source="// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\n\nimport { Client, Dispatcher } from 'undici';\n\nimport { BoundedJsonBody, decodedJsonLimits } from './httpBoundedJson';\nimport { boundedResponseTeardown, finishOwnedOperation } from './httpBoundedTeardown';\nimport { finishDirectHttpsClient } from './httpDirectHttps';\nimport { HttpBudgetError, HttpOperationBudget } from './httpOperationBudget';\nimport { ResponseOwnershipRegistry } from './httpResponseOwnership';\nimport { TransportResourceGate } from './httpResourceGate';\n\nexport interface OwnedJsonResponse {\n    statusCode: number;\n    value: unknown;\n}\n\n/**\n * One owned direct JSON GET, with a fresh dedicated Client supplied by the\n * reviewed transport factory. No redirects, retries, authentication, proxy\n * selection or decompression here. The factory must validate endpoint/trust\n * and use a non-pipelined client, not a shared or retrying dispatcher.\n * The caller owns the operation budget, including time spent in the queue.\n * Only collected decoded identity bytes are bounded, not parsed object RSS.\n */\nexport async function ownedJsonGet(\n    gate: TransportResourceGate,\n    budget: HttpOperationBudget,\n    createClient: () => Client,\n    path: string,\n    byteLimit: number,\n    teardownMs: number\n): Promise<OwnedJsonResponse> {\n    return ownedJsonExchangeGet(gate, budget, () => {\n        const client = createClient();\n        return {\n            get: (requestPath: string): Promise<Dispatcher.ResponseData> =>\n                client.request({ path: requestPath, method: 'GET', idempotent: false, signal: budget.signal }),\n            close: (): Promise<void> => finishDirectHttpsClient(client, false),\n            destroy: (): Promise<void> => finishDirectHttpsClient(client, true)\n        };\n    }, path, byteLimit, teardownMs);\n}\n\nexport interface OwnedJsonExchange {\n    get(path: string): Promise<Dispatcher.ResponseData>;\n    close(): Promise<void>;\n    destroy(): Promise<void>;\n}\n\n/**\n * The factory creates a dedicated origin-bound exchange after reservation and\n * registration. It must bind the same operation budget and quiesce all work\n * when closed or destroyed. No transport retry, redirect or decompression\n * is authorized here. The caller must not share or reuse an exchange.\n */\nexport async function ownedJsonExchangeGet(\n    gate: TransportResourceGate,\n    budget: HttpOperationBudget,\n    createExchange: () => OwnedJsonExchange,\n    path: string,\n    byteLimit: number,\n    teardownMs: number\n): Promise<OwnedJsonResponse> {\n    if (!Number.isSafeInteger(byteLimit) || byteLimit <= 0 ||\n        byteLimit > decodedJsonLimits.kubernetesResponse ||\n        !Number.isSafeInteger(teardownMs) || teardownMs <= 0 || teardownMs > 2147483647 ||\n        !path.startsWith('/') || path.startsWith('//') || /[\\r\\n]/.test(path)) {\n        throw new HttpBudgetError('invalid');\n    }\n    const registry = new ResponseOwnershipRegistry();\n    return finishOwnedOperation(registry, async (): Promise<OwnedJsonResponse> => {\n        budget.remainingMs();\n        const lease = await gate.acquire({ exchanges: 1, kubeResponseBytes: byteLimit }, budget.signal)\n            .catch((error: unknown): never => {\n                budget.remainingMs();\n                throw error;\n            });\n        let exchange: OwnedJsonExchange | undefined;\n        let body: Dispatcher.ResponseData['body'] | undefined;\n        let accumulator: BoundedJsonBody | undefined;\n        const owner = registry.register(lease, boundedResponseTeardown(\n            (): Dispatcher.ResponseData['body'] | undefined => body,\n            {\n                close: async (): Promise<void> => { await exchange?.close(); },\n                destroy: async (): Promise<void> => { await exchange?.destroy(); }\n            }, teardownMs, true));\n        try {\n            budget.remainingMs();\n            exchange = createExchange();\n            accumulator = new BoundedJsonBody(byteLimit);\n            budget.remainingMs();\n            owner.dispatched();\n            const response = await exchange.get(path);\n            body = response.body;\n            owner.headers();\n            budget.remainingMs();\n            const encoding = response.headers['content-encoding'];\n            if (encoding !== undefined && encoding !== 'identity') {\n                throw new HttpBudgetError('invalid');\n            }\n            owner.handOff();\n            for await (const chunk of body) {\n                budget.remainingMs();\n                accumulator.append(chunk as Uint8Array);\n            }\n            budget.remainingMs();\n            const value = accumulator.finishJson();\n            await owner.complete();\n            budget.remainingMs();\n            return { statusCode: response.statusCode, value };\n        } catch (error) {\n            if (budget.signal.aborted) {\n                budget.remainingMs();\n            }\n            throw error;\n        } finally {\n            accumulator?.dispose();\n        }\n    });\n}\n".encode('utf-8')
            direct_candidate_test="// Copyright (c) Microsoft Corporation.\n// Licensed under the MIT license.\n\nimport { strict as assert } from 'node:assert';\nimport { execFileSync } from 'node:child_process';\nimport { mkdtempSync, readFileSync, rmSync } from 'node:fs';\nimport { createServer } from 'node:https';\nimport { AddressInfo, createServer as createTcpServer, Socket } from 'node:net';\nimport { tmpdir } from 'node:os';\nimport { join } from 'node:path';\nimport { setTimeout as delay } from 'node:timers/promises';\nimport { TLSSocket } from 'node:tls';\nimport { describe, it } from 'mocha';\nimport { Client } from 'undici';\n\nimport { createDirectHttpsClient, createKubernetesApiHttpsFactory, DirectHttpsSocketOwner, DirectHttpsTrust, pendingDirectHttpsSockets } from '../../common/httpDirectHttps';\nimport { HttpBudgetError, HttpOperationBudget } from '../../common/httpOperationBudget';\nimport { ownedJsonExchangeGet, ownedJsonGet } from '../../common/httpOwnedJsonGet';\nimport { TransportResourceGate } from '../../common/httpResourceGate';\n\ninterface Fixture {\n    origin: string;\n    ca: string;\n    requests: () => number;\n    names: () => string[];\n}\n\nasync function fixture(san: string, test: (fixture: Fixture) => Promise<void>): Promise<void> {\n    const dir = mkdtempSync(join(tmpdir(), 'nni-direct-tls-'));\n    try {\n        const key = join(dir, 'key.pem');\n        const cert = join(dir, 'cert.pem');\n        execFileSync('/usr/bin/openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes',\n            '-days', '2', '-subj', '/CN=localhost', '-addext', 'subjectAltName=' + san,\n            '-keyout', key, '-out', cert], { timeout: 10000, stdio: 'pipe' });\n        const ca = readFileSync(cert, 'utf8');\n        let requests = 0;\n        const names: string[] = [];\n        const server = createServer({ key: readFileSync(key), cert: ca }, (_req, res) => {\n            requests++;\n            res.end('{\"ok\":true}');\n        });\n        server.on('secureConnection', socket => names.push(socket.servername || ''));\n        await new Promise<void>(resolve => server.listen(0, '127.0.0.1', resolve));\n        const origin = 'https://127.0.0.1:' + (server.address() as AddressInfo).port;\n        try {\n            await test({ origin, ca, requests: () => requests, names: () => [...names] });\n        } finally {\n            server.closeAllConnections();\n            await new Promise<void>((resolve, reject) => server.close(error => error ? reject(error) : resolve()));\n        }\n    } finally {\n        rmSync(dir, { recursive: true, force: true });\n    }\n}\n\nasync function attempt(origin: string, trust: DirectHttpsTrust, success: boolean): Promise<void> {\n    const gate = new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });\n    const budget = new HttpOperationBudget(2000);\n    let client: Client | undefined;\n    try {\n        const work = ownedJsonGet(gate, budget, () => {\n            client = createDirectHttpsClient(origin, trust, budget);\n            return client;\n        }, '/', 32, 1000);\n        if (success) {\n            assert.deepEqual(await work, { statusCode: 200, value: { ok: true } });\n        } else {\n            await assert.rejects(work, { primary: 'operation-failed', failedOwners: 0 });\n        }\n        assert.equal(client?.destroyed, true);\n        assert.equal(gate.snapshot().reserved.exchanges, 0);\n        assert.equal(gate.snapshot().reserved.kubeResponseBytes, 0);\n        assert.equal(gate.snapshot().waiting, 0);\n    } finally {\n        budget.close();\n        await client?.destroy();\n    }\n}\n\ndescribe('HTTP direct verified HTTPS', () => {\n    it('accepts a trusted IP SAN without sending a DNS SNI name', async () => {\n        await fixture('IP:127.0.0.1', async f => {\n            await attempt(f.origin, { ca: f.ca }, true);\n            assert.equal(f.requests(), 1);\n            assert.deepEqual(f.names(), ['']);\n        });\n    });\n\n    it('binds an explicit DNS identity and SNI when connecting to an IP', async () => {\n        await fixture('DNS:localhost', async f => {\n            await attempt(f.origin, { ca: f.ca, serverName: 'localhost' }, true);\n            assert.equal(f.requests(), 1);\n            assert.deepEqual(f.names(), ['localhost']);\n        });\n    });\n\n    it('rejects a trusted certificate with the wrong IP identity before HTTP dispatch', async () => {\n        await fixture('DNS:localhost', async f => {\n            await attempt(f.origin, { ca: f.ca }, false);\n            assert.equal(f.requests(), 0);\n        });\n    });\n\n    it('rejects an incorrect explicit DNS identity before HTTP dispatch', async () => {\n        await fixture('DNS:localhost', async f => {\n            await attempt(f.origin, { ca: f.ca, serverName: 'wrong.invalid' }, false);\n            assert.equal(f.requests(), 0);\n        });\n    });\n\n    it('rejects an untrusted fixture certificate without weakening TLS verification', async () => {\n        await fixture('IP:127.0.0.1', async f => {\n            await attempt(f.origin, {}, false);\n            assert.equal(f.requests(), 0);\n        });\n    });\n\n    it('rejects non-HTTPS and credential-bearing or non-origin configuration', () => {\n        const budget = new HttpOperationBudget(1000);\n        try {\n            for (const origin of ['http://127.0.0.1', 'https://user:secret@localhost',\n                'https://localhost/resource', 'https://localhost/?secret=1', 'https://localhost/#fragment', 'not-a-url']) {\n                assert.throws(() => createDirectHttpsClient(origin, {}, budget), { code: 'invalid' });\n            }\n            for (const serverName of ['*', '*.localhost', 'a/b', '127.0.0.1', 'bad..name', '']) {\n                assert.throws(() => createDirectHttpsClient('https://localhost', { serverName }, budget), { code: 'invalid' });\n            }\n            assert.throws(() => createDirectHttpsClient('https://localhost', { ca: '' }, budget), { code: 'invalid' });\n        } finally {\n            budget.close();\n        }\n    });\n\n    it('refuses creation after the parent operation has been cancelled', () => {\n        const caller = new AbortController();\n        const budget = new HttpOperationBudget(1000, undefined, caller.signal);\n        try {\n            caller.abort('synthetic-secret');\n            assert.throws(() => createDirectHttpsClient('https://localhost', {}, budget), { code: 'cancelled' });\n        } finally {\n            budget.close();\n        }\n    });\n});\n\ninterface MutualFixture {\n    origin: string;\n    ca: string;\n    clientCertificate: string;\n    clientKey: string;\n    otherCertificate: string;\n    otherKey: string;\n    requests: () => number;\n    identities: () => string[];\n}\n\nasync function mutualFixture(test: (fixture: MutualFixture) => Promise<void>): Promise<void> {\n    const dir = mkdtempSync(join(tmpdir(), 'nni-mutual-tls-'));\n    try {\n        const pair = (name: string, extensions: string[]): { cert: string; key: string } => {\n            const key = join(dir, name + '.key.pem');\n            const cert = join(dir, name + '.cert.pem');\n            execFileSync('/usr/bin/openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes',\n                '-days', '2', '-subj', '/CN=' + name, ...extensions, '-keyout', key, '-out', cert],\n            { timeout: 10000, stdio: 'pipe' });\n            return { cert: readFileSync(cert, 'utf8'), key: readFileSync(key, 'utf8') };\n        };\n        const serverPair = pair('localhost', ['-addext', 'subjectAltName=IP:127.0.0.1',\n            '-addext', 'extendedKeyUsage=serverAuth']);\n        const trusted = pair('fixture-client', ['-addext', 'extendedKeyUsage=clientAuth']);\n        const other = pair('untrusted-client', ['-addext', 'extendedKeyUsage=clientAuth']);\n        let requests = 0;\n        const identities: string[] = [];\n        const server = createServer({\n            key: serverPair.key, cert: serverPair.cert, ca: trusted.cert,\n            requestCert: true, rejectUnauthorized: true\n        }, (req, res) => {\n            const socket = req.socket as TLSSocket;\n            assert.equal(socket.authorized, true);\n            identities.push(String(socket.getPeerCertificate().subject.CN));\n            requests++;\n            res.end('{\"ok\":true}');\n        });\n        await new Promise<void>(resolve => server.listen(0, '127.0.0.1', resolve));\n        try {\n            await test({\n                origin: 'https://127.0.0.1:' + (server.address() as AddressInfo).port,\n                ca: serverPair.cert, clientCertificate: trusted.cert, clientKey: trusted.key,\n                otherCertificate: other.cert, otherKey: other.key,\n                requests: () => requests, identities: () => [...identities]\n            });\n        } finally {\n            server.closeAllConnections();\n            await new Promise<void>((resolve, reject) => server.close(error => error ? reject(error) : resolve()));\n        }\n    } finally {\n        rmSync(dir, { recursive: true, force: true });\n    }\n}\n\ndescribe('HTTP direct mutual TLS', () => {\n    it('authenticates the exact trusted client certificate and verifies the server', async () => {\n        await mutualFixture(async f => {\n            await attempt(f.origin, {\n                ca: f.ca, clientCertificate: f.clientCertificate, clientKey: f.clientKey\n            }, true);\n            assert.equal(f.requests(), 1);\n            assert.deepEqual(f.identities(), ['fixture-client']);\n        });\n    });\n\n    it('rejects a missing client certificate without HTTP dispatch', async () => {\n        await mutualFixture(async f => {\n            await attempt(f.origin, { ca: f.ca }, false);\n            assert.equal(f.requests(), 0);\n            assert.deepEqual(f.identities(), []);\n        });\n    });\n\n    it('rejects an untrusted client certificate without HTTP dispatch', async () => {\n        await mutualFixture(async f => {\n            await attempt(f.origin, {\n                ca: f.ca, clientCertificate: f.otherCertificate, clientKey: f.otherKey\n            }, false);\n            assert.equal(f.requests(), 0);\n            assert.deepEqual(f.identities(), []);\n        });\n    });\n\n    it('does not waive server trust when valid client credentials are supplied', async () => {\n        await mutualFixture(async f => {\n            await attempt(f.origin, { clientCertificate: f.clientCertificate, clientKey: f.clientKey }, false);\n            assert.equal(f.requests(), 0);\n        });\n    });\n\n    it('rejects mismatched certificate and private key before creating a dispatcher', async () => {\n        await mutualFixture(async f => {\n            const budget = new HttpOperationBudget(2000);\n            try {\n                assert.throws(() => createDirectHttpsClient(f.origin, {\n                    ca: f.ca, clientCertificate: f.clientCertificate, clientKey: f.otherKey\n                }, budget), { code: 'invalid' });\n                assert.equal(f.requests(), 0);\n            } finally {\n                budget.close();\n            }\n        });\n    });\n\n    it('rejects incomplete empty and malformed client credential pairs without raw errors', () => {\n        const budget = new HttpOperationBudget(1000);\n        try {\n            for (const trust of [\n                { clientCertificate: 'synthetic-secret' },\n                { clientKey: 'synthetic-secret' },\n                { clientCertificate: '', clientKey: 'synthetic-secret' },\n                { clientCertificate: 'synthetic-secret', clientKey: '' },\n                { clientCertificate: 'synthetic-secret', clientKey: 'synthetic-secret' }\n            ]) {\n                assert.throws(() => createDirectHttpsClient('https://localhost', trust, budget),\n                    (error: unknown) => error instanceof Error && (error as { code?: string }).code === 'invalid' &&\n                        !error.message.includes('synthetic-secret') && error.cause === undefined);\n            }\n        } finally {\n            budget.close();\n        }\n    });\n});\n\nasync function apiAttempt(factory: (budget: HttpOperationBudget) => Client, success: boolean): Promise<void> {\n    const gate = new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });\n    const budget = new HttpOperationBudget(2000);\n    let client: Client | undefined;\n    try {\n        const work = ownedJsonGet(gate, budget, () => {\n            client = factory(budget);\n            return client;\n        }, '/', 32, 1000);\n        if (success) {\n            assert.deepEqual(await work, { statusCode: 200, value: { ok: true } });\n        } else {\n            await assert.rejects(work, { primary: 'operation-failed', failedOwners: 0 });\n        }\n        assert.equal(client?.destroyed, true);\n        assert.equal(gate.snapshot().reserved.exchanges, 0);\n        assert.equal(gate.snapshot().reserved.kubeResponseBytes, 0);\n        assert.equal(gate.snapshot().waiting, 0);\n    } finally {\n        budget.close();\n        await client?.destroy();\n    }\n}\n\ndescribe('HTTP scoped Kubernetes API TLS', () => {\n    it('uses verified TLS by default and with explicit false without warning', async () => {\n        await fixture('IP:127.0.0.1', async f => {\n            const warnings: string[] = [];\n            for (const skip of [undefined, false]) {\n                await apiAttempt(createKubernetesApiHttpsFactory(f.origin, {}, skip, msg => warnings.push(msg)), false);\n                await apiAttempt(createKubernetesApiHttpsFactory(f.origin, { ca: f.ca }, skip, msg => warnings.push(msg)), true);\n            }\n            assert.equal(f.requests(), 2);\n            assert.deepEqual(warnings, []);\n        });\n    });\n\n    it('permits only explicit opt-in for the configured HTTPS API and warns once per factory', async () => {\n        await fixture('DNS:localhost', async f => {\n            const warnings: string[] = [];\n            const factory = createKubernetesApiHttpsFactory(f.origin, { serverName: 'wrong.invalid' }, true,\n                msg => warnings.push(msg));\n            await apiAttempt(factory, true);\n            await apiAttempt(factory, true);\n            assert.equal(f.requests(), 2);\n            assert.deepEqual(warnings, ['Kubernetes API TLS certificate verification explicitly disabled']);\n        });\n    });\n\n    it('does not alter verification of the direct factory or another configured API', async () => {\n        await fixture('IP:127.0.0.1', async f => {\n            await apiAttempt(createKubernetesApiHttpsFactory(f.origin, {}, true, () => {}), true);\n            await attempt(f.origin, {}, false);\n            await fixture('IP:127.0.0.1', async other => {\n                await apiAttempt(createKubernetesApiHttpsFactory(other.origin, {}, false, () => {}), false);\n                assert.equal(other.requests(), 0);\n            });\n            assert.equal(f.requests(), 1);\n        });\n    });\n\n    it('does not accept plaintext or invalid origins even with explicit opt-in', () => {\n        const warnings: string[] = [];\n        for (const origin of ['http://127.0.0.1', 'https://user:secret@localhost', 'https://localhost/resource',\n            'https://localhost/?secret=1', 'https://localhost/#fragment', 'not-a-url']) {\n            assert.throws(() => createKubernetesApiHttpsFactory(origin, {}, true, msg => warnings.push(msg)), { code: 'invalid' });\n        }\n        assert.throws(() => createKubernetesApiHttpsFactory('https://localhost', {},\n            'true' as unknown as boolean, msg => warnings.push(msg)), { code: 'invalid' });\n        assert.deepEqual(warnings, []);\n    });\n\n    it('preserves paired client authentication with the scoped exception', async () => {\n        await mutualFixture(async f => {\n            const warnings: string[] = [];\n            await apiAttempt(createKubernetesApiHttpsFactory(f.origin, {\n                clientCertificate: f.clientCertificate, clientKey: f.clientKey\n            }, true, msg => warnings.push(msg)), true);\n            assert.equal(f.requests(), 1);\n            assert.deepEqual(f.identities(), ['fixture-client']);\n            assert.equal(warnings.length, 1);\n        });\n    });\n});\n\nfunction observedGate(getClient: () => Client | undefined, counts: Array<number | undefined>): TransportResourceGate {\n    const gate = new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });\n    const acquire = gate.acquire.bind(gate);\n    gate.acquire = async (request, signal) => {\n        const lease = await acquire(request, signal);\n        return {\n            release: (): void => {\n                const client = getClient();\n                counts.push(client === undefined ? undefined : pendingDirectHttpsSockets(client));\n                lease.release();\n            }\n        };\n    };\n    return gate;\n}\n\nasync function ownedPendingTls(deadline: boolean): Promise<void> {\n    const caller = new AbortController();\n    const counts: Array<number | undefined> = [];\n    let client: Client | undefined;\n    const gate = observedGate(() => client, counts);\n    const peers = new Set<Socket>();\n    let peerCount = 0;\n    let pendingAtHello: number | undefined;\n    let hello = false;\n    const server = createTcpServer(socket => {\n        peerCount++;\n        peers.add(socket);\n        socket.on('error', () => {});\n        socket.once('close', () => peers.delete(socket));\n        socket.once('data', chunk => {\n            hello = chunk.length > 0 && chunk[0] === 22;\n            pendingAtHello = client === undefined ? undefined : pendingDirectHttpsSockets(client);\n            if (!deadline) {\n                caller.abort('synthetic-secret');\n            }\n        });\n    });\n    await new Promise<void>(resolve => server.listen(0, '127.0.0.1', resolve));\n    const budget = new HttpOperationBudget(deadline ? 600 : 1600, undefined, caller.signal);\n    try {\n        const origin = 'https://127.0.0.1:' + (server.address() as AddressInfo).port;\n        await assert.rejects(ownedJsonGet(gate, budget, () => {\n            client = createDirectHttpsClient(origin, {}, budget);\n            return client;\n        }, '/resource', 32, 1000), { primary: deadline ? 'deadline' : 'cancelled', failedOwners: 0 });\n        assert.equal(peerCount, 1);\n        assert.equal(hello, true);\n        assert.equal(pendingAtHello, 1);\n        assert.ok(client);\n        assert.equal(client.destroyed, true);\n        assert.equal(pendingDirectHttpsSockets(client), 0);\n        assert.deepEqual(counts, [0]);\n        assert.equal(gate.snapshot().reserved.exchanges, 0);\n        assert.equal(gate.snapshot().reserved.kubeResponseBytes, 0);\n        for (let i = 0; i < 50 && peers.size !== 0; i++) {\n            await delay(10);\n        }\n        assert.equal(peers.size, 0);\n    } finally {\n        budget.close();\n        await client?.destroy();\n        for (const socket of peers) {\n            socket.destroy();\n        }\n        await new Promise<void>((resolve, reject) => server.close(error => error ? reject(error) : resolve()));\n    }\n}\n\n/** Synthetic fault control; the Socket has no network handle. */\nfunction heldSocket(): { socket: Socket; started: Promise<void> } {\n    const socket = new Socket();\n    let notify!: () => void;\n    const started = new Promise<void>(resolve => { notify = resolve; });\n    socket.destroy = (): Socket => { notify(); return socket; };\n    return { socket, started };\n}\n\nasync function controlledClose(timeout: boolean): Promise<void> {\n    const { socket, started } = heldSocket();\n    const owner = new DirectHttpsSocketOwner();\n    assert.equal(owner.connect(() => socket), socket);\n    const gate = new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });\n    const budget = new HttpOperationBudget(1000);\n    let completed = false;\n    let emitted = false;\n    const dispatcher = { close: async (): Promise<void> => {}, destroy: async (): Promise<void> => {} };\n    try {\n        const work = ownedJsonExchangeGet(gate, budget, () => ({\n            get: async () => { throw new HttpBudgetError('cancelled'); },\n            close: () => owner.finish(dispatcher, false),\n            destroy: () => owner.finish(dispatcher, true)\n        }), '/', 32, timeout ? 60 : 1000);\n        const outcome = assert.rejects(work, { primary: 'cancelled', failedOwners: timeout ? 1 : 0 })\n            .then(() => { completed = true; });\n        await started;\n        assert.equal(owner.pendingSockets, 1);\n        assert.equal(gate.snapshot().reserved.exchanges, 1);\n        assert.equal(completed, false);\n        if (timeout) {\n            await outcome;\n            assert.equal(gate.snapshot().reserved.exchanges, 1);\n        }\n        socket.emit('close');\n        emitted = true;\n        await outcome;\n        await delay(0);\n        assert.equal(owner.pendingSockets, 0);\n        assert.equal(gate.snapshot().reserved.exchanges, timeout ? 1 : 0);\n        assert.equal(gate.snapshot().reserved.kubeResponseBytes, timeout ? 32 : 0);\n    } finally {\n        if (!emitted) {\n            socket.emit('close');\n        }\n        budget.close();\n    }\n}\n\ndescribe('HTTP direct TLS connector ownership remediation', () => {\n    it('waits for actual local socket close before lease release on caller cancellation during TLS', async () => { await ownedPendingTls(false); });\n    it('waits for actual local socket close before lease release on the operation deadline during TLS', async () => { await ownedPendingTls(true); });\n\n    it('waits for actual local socket close before lease release on successful HTTPS', async () => {\n        await fixture('IP:127.0.0.1', async f => {\n            let client: Client | undefined;\n            const counts: Array<number | undefined> = [];\n            const gate = observedGate(() => client, counts);\n            const budget = new HttpOperationBudget(2000);\n            try {\n                assert.deepEqual(await ownedJsonGet(gate, budget, () => {\n                    client = createDirectHttpsClient(f.origin, { ca: f.ca }, budget);\n                    return client;\n                }, '/', 32, 1000), { statusCode: 200, value: { ok: true } });\n                assert.deepEqual(counts, [0]);\n                assert.equal(f.requests(), 1);\n                assert.equal(gate.snapshot().reserved.exchanges, 0);\n            } finally {\n                budget.close();\n                await client?.destroy();\n            }\n        });\n    });\n\n    it('holds a lease until a controlled delayed close event even when dispatcher destroy resolves', async () => { await controlledClose(false); });\n    it('retains the failed lease when local close misses the teardown bound despite late close', async () => { await controlledClose(true); });\n\n    it('fails closed if a connector does not return a socket', async () => {\n        const owner = new DirectHttpsSocketOwner();\n        const gate = new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });\n        const budget = new HttpOperationBudget(1000);\n        const dispatcher = { close: async (): Promise<void> => {}, destroy: async (): Promise<void> => {} };\n        try {\n            await assert.rejects(ownedJsonExchangeGet(gate, budget, () => ({\n                get: async () => { owner.connect(() => undefined); throw new Error('unreachable'); },\n                close: () => owner.finish(dispatcher, false),\n                destroy: () => owner.finish(dispatcher, true)\n            }), '/', 32, 1000), { primary: 'operation-failed', failedOwners: 1 });\n            assert.equal(gate.snapshot().reserved.exchanges, 1);\n            assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);\n        } finally {\n            budget.close();\n        }\n    });\n});\n".encode('utf-8')
            prior_direct_tls=checked_dir(root,d2a8c_pin[0])
            prior_direct_tls_tree=checked_dir(prior_direct_tls,'scratch/candidate')
            prior_direct_tls_raw=safe(prior_direct_tls,'candidate-final.json').read_bytes()
            need(sha(prior_direct_tls_raw)=='e4bbd3f91593d5c5f80516e2a11f2babab0d3b03cc4c5d22701c0c5a7e971726' and prior_direct_tls_raw==safe(prior_direct_tls,'candidate-compiled.json').read_bytes()==safe(prior_direct_tls,'candidate-end.json').read_bytes(),'accepted direct TLS inventory differs')
            prior_direct_tls_before=stage_inventory(prior_direct_tls_tree);write('prior-direct-tls-before.json',prior_direct_tls_before)
            need(len(prior_direct_tls_before)==21942 and prior_direct_tls_before==json_strict(prior_direct_tls_raw),'accepted direct TLS physical tree changed')
            prior_mutual=checked_dir(root,d2a8d_r1_pin[0])
            prior_mutual_tree=checked_dir(prior_mutual,'scratch/candidate')
            prior_mutual_raw=safe(prior_mutual,'candidate-end.json').read_bytes()
            need(sha(prior_mutual_raw)=='5e6762c13fd44da2e1e6b0cd67f92b33d32c4d137cd5b92b43216423d096d986' and prior_mutual_raw==safe(prior_mutual,'candidate-compiled.json').read_bytes(),'R1 mutual TLS inventory differs')
            prior_mutual_before=stage_inventory(prior_mutual_tree);write('prior-mutual-r1-before.json',prior_mutual_before)
            need(len(prior_mutual_before)==21942 and prior_mutual_before==json_strict(prior_mutual_raw),'R1 mutual TLS physical tree changed')
            prior_mutual_r2=checked_dir(root,d2a8d_r2_pin[0])
            prior_mutual_r2_tree=checked_dir(prior_mutual_r2,'scratch/candidate')
            prior_mutual_r2_raw=safe(prior_mutual_r2,'candidate-final.json').read_bytes()
            need(prior_mutual_r2_raw==prior_mutual_raw==safe(prior_mutual_r2,'candidate-compiled.json').read_bytes()==safe(prior_mutual_r2,'candidate-end.json').read_bytes(),'accepted R2 mutual TLS inventory differs')
            prior_mutual_r2_before=stage_inventory(prior_mutual_r2_tree);write('prior-mutual-r2-before.json',prior_mutual_r2_before)
            need(len(prior_mutual_r2_before)==21942 and prior_mutual_r2_before==json_strict(prior_mutual_r2_raw),'R2 mutual TLS physical tree changed')
            prior_mutual_r2_tmp=checked_dir(prior_mutual_r2,'scratch/tmp')
            prior_mutual_r2_tmp_before=temp_inventory(prior_mutual_r2_tmp);write('prior-mutual-r2-tmp-before.json',prior_mutual_r2_tmp_before)
            need(not prior_mutual_r2_tmp_before,'accepted R2 temporary directory changed')
            prior_mutual_tmp=checked_dir(prior_mutual,'scratch/tmp')
            prior_mutual_tmp_before=temp_inventory(prior_mutual_tmp);write('prior-mutual-r1-tmp-before.json',prior_mutual_tmp_before)
            need(prior_mutual_tmp_before==json_strict(safe(prior_mutual_r2,'prior-mutual-r1-tmp-before.json').read_bytes()),'retained R1 temporary metadata differs from accepted R2')
            cache_rel='node_modules/v8-compile-cache-lib/v8-compile-cache.js'
            cache_raw=safe(work,cache_rel).read_bytes()
            need(sha(cache_raw)==initial[cache_rel]['sha256'] and len(cache_raw)==initial[cache_rel]['size'],'compile-cache source differs from accepted tree')
            (run/'review-v8-compile-cache.js').write_bytes(cache_raw)
            need(b'DISABLE_V8_COMPILE_CACHE' in cache_raw,'compile-cache disable control missing')
            write('compile-cache-source-identity.json',{'path':cache_rel,'sha256':sha(cache_raw),'bytes':len(cache_raw)})
            prior_scoped=checked_dir(root,d2a8e_pin[0])
            prior_scoped_tree=checked_dir(prior_scoped,'scratch/candidate')
            prior_scoped_raw=safe(prior_scoped,'candidate-final.json').read_bytes()
            need(sha(prior_scoped_raw)=='7513a7ad0f921fa04d0e36f150079849a37e962ca12055ebd69fa57eb5286607' and prior_scoped_raw==safe(prior_scoped,'candidate-compiled.json').read_bytes()==safe(prior_scoped,'candidate-end.json').read_bytes(),'accepted scoped API TLS inventory differs')
            prior_scoped_before=stage_inventory(prior_scoped_tree);write('prior-scoped-before.json',prior_scoped_before)
            need(len(prior_scoped_before)==21942 and prior_scoped_before==json_strict(prior_scoped_raw),'accepted scoped TLS physical tree changed')
            prior_scoped_tmp=checked_dir(prior_scoped,'scratch/tmp')
            prior_scoped_tmp_before=temp_inventory(prior_scoped_tmp);write('prior-scoped-tmp-before.json',prior_scoped_tmp_before)
            need(not prior_scoped_tmp_before,'accepted scoped TLS temporary directory changed')
            for rel,archive in [('common/httpDirectHttps.ts','candidate-source.ts'),('test/common/httpDirectHttps.test.ts','candidate-test.ts')]:
                raw=git('show',topic+':'+manager+rel)
                need(raw==safe(prior_scoped,archive).read_bytes(),'published scoped TLS bytes differ '+rel)
                target=work/rel;target.parent.mkdir(parents=True,exist_ok=True)
                with target.open('xb') as f:f.write(raw)
                retained_paths[rel]=raw
                (run/('prior-scoped-'+archive)).write_bytes(raw)
            prior_proxy_r1=checked_dir(root,d2a8f_r1_pin[0])
            prior_proxy_r1_tree=checked_dir(prior_proxy_r1,'scratch/candidate')
            prior_proxy_r1_raw=safe(prior_proxy_r1,'candidate-end.json').read_bytes()
            need(sha(prior_proxy_r1_raw)=='c6a35c5477f8164fb0da861971f2b192612e4543cd8f0cfa9ef599e665c374cf' and prior_proxy_r1_raw==safe(prior_proxy_r1,'candidate-compiled.json').read_bytes(),'R1 proxy selection inventory differs')
            prior_proxy_r1_before=stage_inventory(prior_proxy_r1_tree);write('prior-proxy-r1-before.json',prior_proxy_r1_before)
            need(len(prior_proxy_r1_before)==21946 and prior_proxy_r1_before==json_strict(prior_proxy_r1_raw),'R1 proxy selection physical tree changed')
            prior_proxy_r1_tmp=checked_dir(prior_proxy_r1,'scratch/tmp')
            prior_proxy_r1_tmp_before=temp_inventory(prior_proxy_r1_tmp);write('prior-proxy-r1-tmp-before.json',prior_proxy_r1_tmp_before)
            need(not prior_proxy_r1_tmp_before,'R1 proxy selection temporary directory changed')
            prior_proxy_r2=checked_dir(root,d2a8f_r2_pin[0])
            prior_proxy_r2_tree=checked_dir(prior_proxy_r2,'scratch/candidate')
            prior_proxy_r2_raw=safe(prior_proxy_r2,'candidate-final.json').read_bytes()
            need(sha(prior_proxy_r2_raw)=='e824ad95a199d26a16d0d7b4124b9d1f018fd483d973422263a95284813a421e' and prior_proxy_r2_raw==safe(prior_proxy_r2,'candidate-compiled.json').read_bytes()==safe(prior_proxy_r2,'candidate-end.json').read_bytes(),'accepted proxy selection inventory differs')
            prior_proxy_r2_before=stage_inventory(prior_proxy_r2_tree);write('prior-proxy-r2-before.json',prior_proxy_r2_before)
            need(len(prior_proxy_r2_before)==21946 and prior_proxy_r2_before==json_strict(prior_proxy_r2_raw),'accepted proxy selection physical tree changed')
            prior_proxy_r2_tmp=checked_dir(prior_proxy_r2,'scratch/tmp')
            prior_proxy_r2_tmp_before=temp_inventory(prior_proxy_r2_tmp);write('prior-proxy-r2-tmp-before.json',prior_proxy_r2_tmp_before)
            need(not prior_proxy_r2_tmp_before,'accepted proxy selection temporary directory changed')
            for rel,archive in [('common/httpProxySelection.ts','candidate-source.ts'),('test/common/httpProxySelection.test.ts','candidate-test.ts')]:
                raw=git('show',topic+':'+manager+rel)
                need(raw==safe(prior_proxy_r2,archive).read_bytes(),'published proxy selection bytes differ '+rel)
                target=work/rel;target.parent.mkdir(parents=True,exist_ok=True)
                with target.open('xb') as f:f.write(raw)
                retained_paths[rel]=raw
                (run/('prior-proxy-r2-'+archive)).write_bytes(raw)
            prior_connect=checked_dir(root,d2a8g_pin[0])
            prior_connect_tree=checked_dir(prior_connect,'scratch/candidate')
            prior_connect_raw=safe(prior_connect,'candidate-final.json').read_bytes()
            need(sha(prior_connect_raw)=='728cf92e8a87026e8965dbf387156ff210d575129f32bba67ec088a8454a5fdd' and prior_connect_raw==safe(prior_connect,'candidate-compiled.json').read_bytes()==safe(prior_connect,'candidate-end.json').read_bytes(),'accepted CONNECT inventory differs')
            prior_connect_before=stage_inventory(prior_connect_tree);write('prior-connect-before.json',prior_connect_before)
            need(len(prior_connect_before)==21950 and prior_connect_before==json_strict(prior_connect_raw),'accepted CONNECT physical tree changed')
            prior_connect_tmp=checked_dir(prior_connect,'scratch/tmp')
            prior_connect_tmp_before=temp_inventory(prior_connect_tmp);write('prior-connect-tmp-before.json',prior_connect_tmp_before)
            need(not prior_connect_tmp_before,'accepted CONNECT temporary directory changed')
            for rel,archive in [('common/httpProxyHttps.ts','candidate-source.ts'),('test/common/httpProxyHttps.test.ts','candidate-test.ts')]:
                raw=git('show',connect_topic+':'+manager+rel)
                need(raw==safe(prior_connect,archive).read_bytes(),'published CONNECT bytes differ '+rel)
                target=work/rel;target.parent.mkdir(parents=True,exist_ok=True)
                with target.open('xb') as f:f.write(raw)
                retained_paths[rel]=raw
                (run/('prior-connect-'+archive)).write_bytes(raw)
            prior_owned_proxy=checked_dir(root,d2a8h_pin[0])
            prior_owned_proxy_tree=checked_dir(prior_owned_proxy,'scratch/candidate')
            prior_owned_proxy_raw=safe(prior_owned_proxy,'candidate-final.json').read_bytes()
            need(sha(prior_owned_proxy_raw)=='3512d75addc2e5ef50369b92800b3092639e89a2587c2eec73875a97e0d75161' and prior_owned_proxy_raw==safe(prior_owned_proxy,'candidate-compiled.json').read_bytes()==safe(prior_owned_proxy,'candidate-end.json').read_bytes(),'accepted owned proxy inventory differs')
            prior_owned_proxy_before=stage_inventory(prior_owned_proxy_tree);write('prior-owned-proxy-before.json',prior_owned_proxy_before)
            need(len(prior_owned_proxy_before)==21950 and prior_owned_proxy_before==json_strict(prior_owned_proxy_raw),'accepted owned proxy physical tree changed')
            prior_owned_proxy_tmp=checked_dir(prior_owned_proxy,'scratch/tmp')
            prior_owned_proxy_tmp_before=temp_inventory(prior_owned_proxy_tmp);write('prior-owned-proxy-tmp-before.json',prior_owned_proxy_tmp_before)
            need(not prior_owned_proxy_tmp_before,'accepted owned proxy temporary directory changed')
            for rel,archive in [('common/httpOwnedJsonGet.ts','candidate-source.ts'),('test/common/httpProxyHttps.test.ts','candidate-test.ts')]:
                raw=git('show',owned_proxy_topic+':'+manager+rel)
                need(raw==safe(prior_owned_proxy,archive).read_bytes(),'published owned proxy differs '+rel)
                target=safe(work,rel)
                need(target.read_bytes()==retained_paths[rel],'historical overlay base differs '+rel)
                target.write_bytes(raw)
                retained_paths[rel]=raw
                (run/('prior-owned-proxy-'+archive)).write_bytes(raw)
            prior_proxy_mutual=checked_dir(root,d2a8i_pin[0])
            prior_proxy_mutual_tree=checked_dir(prior_proxy_mutual,'scratch/candidate')
            prior_proxy_mutual_raw=safe(prior_proxy_mutual,'candidate-final.json').read_bytes()
            need(sha(prior_proxy_mutual_raw)=='fffc3cf1792e250bdd987d53eaad7a5f6d4e037a3ee908f13816409e1a4d5938' and prior_proxy_mutual_raw==safe(prior_proxy_mutual,'candidate-compiled.json').read_bytes()==safe(prior_proxy_mutual,'candidate-end.json').read_bytes(),'accepted mutual CONNECT inventory differs')
            prior_proxy_mutual_before=stage_inventory(prior_proxy_mutual_tree);write('prior-proxy-mutual-before.json',prior_proxy_mutual_before)
            need(len(prior_proxy_mutual_before)==21950 and prior_proxy_mutual_before==json_strict(prior_proxy_mutual_raw),'accepted mutual CONNECT physical tree changed')
            prior_proxy_mutual_tmp=checked_dir(prior_proxy_mutual,'scratch/tmp')
            prior_proxy_mutual_tmp_before=temp_inventory(prior_proxy_mutual_tmp);write('prior-proxy-mutual-tmp-before.json',prior_proxy_mutual_tmp_before)
            need(not prior_proxy_mutual_tmp_before,'accepted mutual CONNECT temporary directory changed')
            for rel,archive in [('common/httpProxyHttps.ts','candidate-source.ts'),('test/common/httpProxyHttps.test.ts','candidate-test.ts')]:
                raw=git('show',proxy_mutual_topic+':'+manager+rel)
                need(raw==safe(prior_proxy_mutual,archive).read_bytes(),'published mutual CONNECT differs '+rel)
                target=safe(work,rel)
                need(target.read_bytes()==retained_paths[rel],'historical overlay base differs '+rel)
                target.write_bytes(raw)
                retained_paths[rel]=raw
                (run/('prior-proxy-mutual-'+archive)).write_bytes(raw)
            prior_proxy_scoped=checked_dir(root,d2a8j_pin[0])
            prior_proxy_scoped_tree=checked_dir(prior_proxy_scoped,'scratch/candidate')
            prior_proxy_scoped_raw=safe(prior_proxy_scoped,'candidate-final.json').read_bytes()
            need(sha(prior_proxy_scoped_raw)=='304d9e025b351764e7a8337c8dbe590306883d22c2cc1ee1e8e7c8285dab94bb' and prior_proxy_scoped_raw==safe(prior_proxy_scoped,'candidate-compiled.json').read_bytes()==safe(prior_proxy_scoped,'candidate-end.json').read_bytes(),'accepted scoped CONNECT inventory differs')
            prior_proxy_scoped_before=stage_inventory(prior_proxy_scoped_tree);write('prior-proxy-scoped-before.json',prior_proxy_scoped_before)
            need(len(prior_proxy_scoped_before)==21950 and prior_proxy_scoped_before==json_strict(prior_proxy_scoped_raw),'accepted scoped CONNECT physical tree changed')
            prior_proxy_scoped_tmp=checked_dir(prior_proxy_scoped,'scratch/tmp')
            prior_proxy_scoped_tmp_before=temp_inventory(prior_proxy_scoped_tmp);write('prior-proxy-scoped-tmp-before.json',prior_proxy_scoped_tmp_before)
            need(not prior_proxy_scoped_tmp_before,'accepted scoped CONNECT temporary directory changed')
            for rel,archive in [('common/httpProxyHttps.ts','candidate-source.ts'),('test/common/httpProxyHttps.test.ts','candidate-test.ts')]:
                raw=git('show',topic+':'+manager+rel)
                need(raw==safe(prior_proxy_scoped,archive).read_bytes(),'published scoped CONNECT differs '+rel)
                target=safe(work,rel)
                need(target.read_bytes()==retained_paths[rel],'historical overlay base differs '+rel)
                target.write_bytes(raw)
                retained_paths[rel]=raw
                (run/('prior-proxy-scoped-'+archive)).write_bytes(raw)
            prior_phase_events=checked_dir(root,d2a8k1_pin[0])
            prior_phase_events_tree=checked_dir(prior_phase_events,'scratch/candidate')
            prior_phase_events_raw=safe(prior_phase_events,'candidate-final.json').read_bytes()
            need(sha(prior_phase_events_raw)=='d2b70888fab4aecc299ba6ff39fa93392cda0cb77b84cdc09c8c696f5352af85' and prior_phase_events_raw==safe(prior_phase_events,'candidate-compiled.json').read_bytes()==safe(prior_phase_events,'candidate-end.json').read_bytes(),'accepted phase-event inventory differs')
            prior_phase_events_before=stage_inventory(prior_phase_events_tree);write('prior-phase-events-before.json',prior_phase_events_before)
            need(len(prior_phase_events_before)==21950 and prior_phase_events_before==json_strict(prior_phase_events_raw),'accepted phase-event physical tree changed')
            prior_phase_events_tmp=checked_dir(prior_phase_events,'scratch/tmp')
            prior_phase_events_tmp_before=temp_inventory(prior_phase_events_tmp);write('prior-phase-events-tmp-before.json',prior_phase_events_tmp_before)
            need(not prior_phase_events_tmp_before,'accepted phase-event temporary directory changed')
            need(candidate_source==safe(prior_phase_events,'candidate-source.ts').read_bytes()==retained_paths['common/httpProxyHttps.ts'],'diagnostic unexpectedly changes production source')
            prior_observer=safe(prior_phase_events,'candidate-test.ts').read_bytes()
            need(sha(prior_observer)=='c1bbd2eccace94ccd482c9518716dc1b66503df410407ec05d9c1f69aae58ff5','accepted phase-event diagnostic test differs')
            (run/'prior-phase-events-candidate-test.ts').write_bytes(prior_observer)
            prior_pending_tls=checked_dir(root,d2a8k2a_pin[0])
            prior_pending_tls_tree=checked_dir(prior_pending_tls,'scratch/candidate')
            prior_pending_tls_raw=safe(prior_pending_tls,'candidate-final.json').read_bytes()
            need(sha(prior_pending_tls_raw)=='ab9146f985a449361fd1275c36af619ab326f4f2ca15c4d18af1f9e57f6f59bf','accepted pending TLS final inventory digest differs')
            need(prior_pending_tls_raw==safe(prior_pending_tls,'candidate-compiled.json').read_bytes()==safe(prior_pending_tls,'candidate-end.json').read_bytes(),'accepted pending TLS compiled/final/end inventories differ')
            prior_pending_tls_before=stage_inventory(prior_pending_tls_tree);write('prior-pending-tls-before.json',prior_pending_tls_before)
            need(len(prior_pending_tls_before)==21950 and prior_pending_tls_before==json_strict(prior_pending_tls_raw),'accepted pending TLS physical tree changed')
            prior_pending_tls_tmp=checked_dir(prior_pending_tls,'scratch/tmp')
            prior_pending_tls_tmp_before=temp_inventory(prior_pending_tls_tmp);write('prior-pending-tls-tmp-before.json',prior_pending_tls_tmp_before)
            need(not prior_pending_tls_tmp_before,'accepted pending TLS temporary directory changed')
            need(candidate_source==safe(prior_pending_tls,'candidate-source.ts').read_bytes() and candidate_test==safe(prior_pending_tls,'candidate-test.ts').read_bytes(),'prior diagnostic source/test differs')
            candidate_paths={}
            candidate_ids=[]
            for rel,raw,archive in [('common/httpProxyHttps.ts',candidate_source,'candidate-source.ts'),('test/common/httpProxyHttps.test.ts',candidate_test,'candidate-test.ts'),('common/httpDirectHttps.ts',direct_candidate_source,'candidate-direct-source.ts'),('common/httpOwnedJsonGet.ts',owned_candidate_source,'candidate-owned-source.ts'),('test/common/httpDirectHttps.test.ts',direct_candidate_test,'candidate-direct-test.ts')]:
                target=safe(work,rel)
                need(target.read_bytes()==retained_paths[rel] and target.read_bytes()==git('show',topic+':'+manager+rel),'published overlay base differs '+rel)
                target.write_bytes(raw)
                retained_paths[rel]=raw
                (run/archive).write_bytes(raw)
                candidate_ids.append({'path':manager+rel,'archive':archive,'sha256':sha(raw),'git_blob':hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest(),'bytes':len(raw)})
            write('candidate-identities.json',candidate_ids)
            lint_config=git('show',topic+':'+manager+'.eslintrc')
            need(gs('rev-parse',topic+':'+manager+'.eslintrc')=='fdd61933e43ccc6f0fc4de8c5dfdc3f2a3f0b0b1','lint config changed')
            (work/'.eslintrc').write_bytes(lint_config);(run/'eslintrc.json').write_bytes(lint_config)
            fixture=stage_inventory(work);write('candidate-fixture-before.json',fixture)
            setup_delta=graph_delta(initial,fixture);write('candidate-setup-delta.json',setup_delta)
            need(not setup_delta['removed'] and not setup_delta['changed'] and set(setup_delta['added'])=={'common','common/httpResourceGate.ts','test','test/common','test/common/httpResourceGate.test.ts','.eslintrc','common/httpOperationBudget.ts','test/common/httpOperationBudget.test.ts','common/httpBoundedJson.ts','test/common/httpBoundedJson.test.ts','common/httpResponseOwnership.ts','test/common/httpResponseOwnership.test.ts','common/httpBoundedTeardown.ts','test/common/httpBoundedTeardown.test.ts','common/httpPhaseTimer.ts','test/common/httpPhaseTimer.test.ts','common/httpRetryPolicy.ts','test/common/httpRetryPolicy.test.ts','common/httpOwnedJsonGet.ts','test/common/httpOwnedJsonGet.test.ts','common/httpDirectHttps.ts','test/common/httpDirectHttps.test.ts','common/httpProxySelection.ts','test/common/httpProxySelection.test.ts','common/httpProxyHttps.ts','test/common/httpProxyHttps.test.ts'},'unexpected candidate setup change')
            home=scratch/'home';home.mkdir()
            tmp=scratch/'tmp';tmp.mkdir()
            ip=shutil.which('ip',path='/usr/sbin:/usr/bin:/sbin:/bin')
            unshare=shutil.which('unshare',path='/usr/bin:/bin')
            need(ip and unshare,'required namespace tools missing')
            env={'HOME':str(home),'TMPDIR':str(tmp),'PATH':str(node.parent)+':/usr/bin:/bin','LANG':'C.UTF-8','LC_ALL':'C.UTF-8','GIT_CONFIG_NOSYSTEM':'1','GIT_CONFIG_GLOBAL':'/dev/null','GIT_TERMINAL_PROMPT':'0','PYTHONDONTWRITEBYTECODE':'1','DISABLE_V8_COMPILE_CACHE':'1','NODE_DISABLE_COMPILE_CACHE':'1','npm_config_offline':'true','npm_config_ignore_scripts':'true','npm_config_audit':'false','npm_config_fund':'false','npm_config_update_notifier':'false','npm_config_userconfig':str(scratch/'user.npmrc'),'npm_config_globalconfig':str(scratch/'global.npmrc')}
            for n in ('user.npmrc','global.npmrc'):
                with (scratch/n).open('xb'):pass
            env['NNI_PHASE_OBSERVATIONS']=str(run/'phase-observations.jsonl')
            env['NNI_PENDING_TLS_OBSERVATIONS']=str(run/'pending-tls-observations.jsonl')
            write('candidate-environment.json',env)
            ns=run/'namespace-controller.py'
            ns.write_text("""import json,os,subprocess,sys
from pathlib import Path
out=Path(sys.argv[1]);ip=sys.argv[2];argv=sys.argv[3:]
def state():
    links=json.loads(subprocess.check_output([ip,'-j','link','show']))
    r4=json.loads(subprocess.check_output([ip,'-j','-4','route','show','table','all']))
    r6=json.loads(subprocess.check_output([ip,'-j','-6','route','show','table','all']))
    return {'links':links,'routes4':r4,'routes6':r6,'pid':os.getpid()}
def isolated(s):
    return [x['ifname'] for x in s['links']]==['lo'] and not s['routes4'] and not s['routes6']
before=state();assert isolated(before),before
loopback_test=out.name=='focused-tests-namespace.json'
active=None
try:
    if loopback_test:
        subprocess.check_call([ip,'link','set','lo','up'])
        active=state()
        assert [x['ifname'] for x in active['links']]==['lo'],active
        assert all(r.get('dev')=='lo' and r.get('type') in ('local','broadcast') for r in active['routes4']+active['routes6']),active
        assert 'UP' in active['links'][0]['flags'],active
        out.with_name('focused-tests-loopback-active.json').write_text(json.dumps(active,indent=2)+'\\n')
    code=subprocess.run(argv).returncode
finally:
    if loopback_test:
        subprocess.check_call([ip,'link','set','lo','down'])
        subprocess.check_call([ip,'-4','addr','flush','dev','lo'])
        subprocess.check_call([ip,'-6','addr','flush','dev','lo'])
    after=state();out.write_text(json.dumps({'before':before,'after':after},indent=2)+'\\n');assert isolated(after),after
sys.exit(code)
""",encoding='utf-8')
            receipts=[]
            def command(label,argv,wd,timeout=600,allowed_exits=(0,)):
                out=run/(label+'.stdout');err=run/(label+'.stderr');net=run/(label+'-namespace.json')
                cmd=[unshare,'--user','--map-root-user','--net','--pid','--fork','--mount-proc','--kill-child','--','/usr/bin/python3','-I','-B',str(ns),str(net),ip,*map(str,argv)]
                write(label+'-tmp-before.json',temp_inventory(tmp))
                start=time.monotonic_ns()
                with out.open('xb') as o,err.open('xb') as e:
                    with subprocess.Popen(cmd,cwd=wd,env=env,stdout=o,stderr=e,start_new_session=True) as proc:
                        try:code=proc.wait(timeout=timeout)
                        except subprocess.TimeoutExpired:
                            try:os.killpg(proc.pid,signal.SIGKILL)
                            except ProcessLookupError:pass
                            proc.wait();code=124
                row={'name':label,'argv':cmd,'cwd':str(wd),'exit':code,'elapsed_monotonic_ns':time.monotonic_ns()-start,'stdout_sha256':digest(out),'stderr_sha256':digest(err)}
                receipts.append(row);write('command-receipts.json',receipts);print(label,'exit',code,flush=True)
                write(label+'-tmp-after.json',temp_inventory(tmp))
                need(code in allowed_exits,'direct TLS ownership remediation command failed '+label)
                n=json_strict(safe(run,net.name).read_bytes())
                for b in n.values():
                    need([x['ifname'] for x in b['links']]==['lo'] and not b['routes4'] and not b['routes6'],'namespace isolation failure')
                if label=='focused-tests':
                    active=json_strict(safe(run,'focused-tests-loopback-active.json').read_bytes())
                    need([x['ifname'] for x in active['links']]==['lo'] and 'UP' in active['links'][0]['flags'] and all(r.get('dev')=='lo' and r.get('type') in ('local','broadcast') for r in active['routes4']+active['routes6']),'unexpected active namespace route')
                return out.read_bytes()
            try:
                tsc=safe(work,'node_modules/typescript/bin/tsc')
                eslint=safe(work,'node_modules/eslint/bin/eslint.js')
                mocha=safe(work,'node_modules/mocha/bin/mocha.js')
                need(command('version-node',[node,'--version'],work,30)==safe(review,'node.stdout').read_bytes(),'Node version changed')
                need(command('version-typescript',[node,tsc,'--version'],work,30).decode().strip()=='Version 5.9.3','TypeScript version differs')
                command('version-openssl',['/usr/bin/openssl','version'],work,30)
                write('openssl-identity.json',{'path':'/usr/bin/openssl','sha256':digest(Path('/usr/bin/openssl'))})
                command('focused-compile',[node,tsc,'--strict','--noImplicitReturns','--noUnusedParameters','--noPropertyAccessFromIndexSignature','--allowUnreachableCode','false','--noEmitOnError','--target','ESNext','--module','CommonJS','--esModuleInterop','--types','node,mocha','--rootDir','.','--outDir','emitted',*retained_paths,*candidate_paths],work,180)
                compile_inventory=stage_inventory(work);write('candidate-compiled.json',compile_inventory)
                delta=graph_delta(fixture,compile_inventory);write('candidate-compile-delta.json',delta)
                need(not delta['changed'] and not delta['removed'] and set(delta['added'])=={'emitted','emitted/common','emitted/common/httpResourceGate.js','emitted/test','emitted/test/common','emitted/test/common/httpResourceGate.test.js','emitted/common/httpOperationBudget.js','emitted/test/common/httpOperationBudget.test.js','emitted/common/httpBoundedJson.js','emitted/test/common/httpBoundedJson.test.js','emitted/common/httpResponseOwnership.js','emitted/test/common/httpResponseOwnership.test.js','emitted/common/httpBoundedTeardown.js','emitted/test/common/httpBoundedTeardown.test.js','emitted/common/httpPhaseTimer.js','emitted/test/common/httpPhaseTimer.test.js','emitted/common/httpRetryPolicy.js','emitted/test/common/httpRetryPolicy.test.js','emitted/common/httpOwnedJsonGet.js','emitted/test/common/httpOwnedJsonGet.test.js','emitted/common/httpDirectHttps.js','emitted/test/common/httpDirectHttps.test.js','emitted/common/httpProxySelection.js','emitted/test/common/httpProxySelection.test.js','emitted/common/httpProxyHttps.js','emitted/test/common/httpProxyHttps.test.js'},'unexpected emitted paths')
                for i,rel in enumerate(('emitted/common/httpResourceGate.js','emitted/test/common/httpResourceGate.test.js','emitted/common/httpOperationBudget.js','emitted/test/common/httpOperationBudget.test.js','emitted/common/httpBoundedJson.js','emitted/test/common/httpBoundedJson.test.js','emitted/common/httpResponseOwnership.js','emitted/test/common/httpResponseOwnership.test.js','emitted/common/httpBoundedTeardown.js','emitted/test/common/httpBoundedTeardown.test.js','emitted/common/httpPhaseTimer.js','emitted/test/common/httpPhaseTimer.test.js','emitted/common/httpRetryPolicy.js','emitted/test/common/httpRetryPolicy.test.js','emitted/common/httpOwnedJsonGet.js','emitted/test/common/httpOwnedJsonGet.test.js','emitted/common/httpDirectHttps.js','emitted/test/common/httpDirectHttps.test.js','emitted/common/httpProxySelection.js','emitted/test/common/httpProxySelection.test.js','emitted/common/httpProxyHttps.js','emitted/test/common/httpProxyHttps.test.js')):
                    raw=safe(work,rel).read_bytes()
                    if i<16 and i!=14:
                        need(raw==safe(prior_undici_r2,'emitted-'+str(i)+'.js').read_bytes()==safe(prior_transport,'emitted-'+str(i)+'.js').read_bytes()==safe(prior_direct_tls,'emitted-'+str(i)+'.js').read_bytes()==safe(prior_mutual_r2,'emitted-'+str(i)+'.js').read_bytes(),'published recompilation differs from accepted evidence '+rel)
                    if i<18 and i not in (14,16,17):
                        need(raw==safe(prior_scoped,'emitted-'+str(i)+'.js').read_bytes(),'published scoped TLS recompilation differs '+rel)
                    if i<20 and i not in (14,16,17):
                        need(raw==safe(prior_proxy_r2,'emitted-'+str(i)+'.js').read_bytes(),'published proxy selection recompilation differs '+rel)
                    if i not in (14,16,17,20,21):
                        need(raw==safe(prior_connect,'emitted-'+str(i)+'.js').read_bytes(),'published CONNECT recompilation differs '+rel)
                    if i not in (14,16,17,20,21):
                        need(raw==safe(prior_owned_proxy,'emitted-'+str(i)+'.js').read_bytes(),'published owned proxy recompilation differs '+rel)
                    if i not in (14,16,17,20,21):
                        need(raw==safe(prior_proxy_mutual,'emitted-'+str(i)+'.js').read_bytes(),'published mutual CONNECT recompilation differs '+rel)
                    if i not in (14,16,17,21):
                        need(raw==safe(prior_proxy_scoped,'emitted-'+str(i)+'.js').read_bytes(),'accepted scoped CONNECT recompilation differs '+rel)
                    if i not in (14,16,17,21):
                        need(raw==safe(prior_phase_events,'emitted-'+str(i)+'.js').read_bytes(),'accepted phase-event recompilation differs '+rel)
                    if i not in (14,16,17):
                        need(raw==safe(prior_pending_tls,'emitted-'+str(i)+'.js').read_bytes(),'accepted pending TLS recompilation differs '+rel)
                    (run/('emitted-'+str(i)+'.js')).write_bytes(raw)
                command('focused-lint',[node,eslint,'--max-warnings=0','common/httpResourceGate.ts','common/httpOperationBudget.ts','common/httpBoundedJson.ts','common/httpResponseOwnership.ts','common/httpBoundedTeardown.ts','common/httpPhaseTimer.ts','common/httpRetryPolicy.ts','common/httpOwnedJsonGet.ts','common/httpDirectHttps.ts','common/httpProxySelection.ts','common/httpProxyHttps.ts'],work,120)
                raw=command('focused-tests',[node,mocha,'--no-config','--no-package','--no-color','--reporter','json','--timeout','5000','emitted/test/common/httpResourceGate.test.js','emitted/test/common/httpOperationBudget.test.js','emitted/test/common/httpBoundedJson.test.js','emitted/test/common/httpResponseOwnership.test.js','emitted/test/common/httpBoundedTeardown.test.js','emitted/test/common/httpPhaseTimer.test.js','emitted/test/common/httpRetryPolicy.test.js','emitted/test/common/httpOwnedJsonGet.test.js','emitted/test/common/httpDirectHttps.test.js','emitted/test/common/httpProxySelection.test.js','emitted/test/common/httpProxyHttps.test.js'],work,120)
                result=json_strict(raw);write('focused-tests.json',result)
                remaining_tmp=temp_inventory(tmp)
                write('tls-fixture-cleanup.json',{'temporary_directory_empty':not remaining_tmp,'remaining_metadata':remaining_tmp})
                need(not remaining_tmp and not any(tmp.iterdir()),'unexpected retained TLS temporary fixture files')
                expected_titles=["HTTP transport resource gate uses the approved aggregate defaults","HTTP transport resource gate reserves multiple dimensions atomically at the exact limit","HTTP transport resource gate preserves FIFO and prevents smaller requests bypassing the head","HTTP transport resource gate rejects a full queue without changing reservations","HTTP transport resource gate rejects already-aborted acquisition without exposing the reason","HTTP transport resource gate cancels a blocked head and immediately grants an eligible successor","HTTP transport resource gate removes a cancelled middle waiter without reordering others","HTTP transport resource gate keeps granted ownership after abort until idempotent release","HTTP transport resource gate rejects invalid and over-capacity inputs before allocation","HTTP transport resource gate copies configuration requests and snapshots instead of aliasing them","HTTP transport resource gate allows immediate acquisitions but no waiting with zero queue capacity","HTTP transport resource gate does not lose queued cancellation when an earlier listener stops propagation","HTTP operation budget uses the approved provisional timeout and retry defaults","HTTP operation budget rejects invalid durations and retry limits","HTTP operation budget counts only explicitly claimed additional dispatches","HTTP operation budget shares one allowance across independent children and auth replay claims","HTTP operation budget honors a zero additional-dispatch allowance","HTTP operation budget caps each phase without extending the parent deadline","HTTP operation budget sanitizes an already-aborted parent and spends no allowance","HTTP operation budget propagates parent cancellation despite stopped event propagation","HTTP operation budget removes the parent listener on idempotent close","HTTP operation budget aborts on elapsed deadline and preserves its first terminal reason","HTTP operation budget cancels a resource waiter on deadline without releasing another lease","HTTP operation budget closes children without closing their parent or consuming retries","HTTP operation budget inherits the parent absolute deadline and rejects independent retry allowances","HTTP operation budget detects an expired deadline before delayed timer callbacks run","HTTP bounded JSON body records the approved provisional per-message decoded byte limits","HTTP bounded JSON body accepts a complete body at the exact byte limit","HTTP bounded JSON body rejects a single over-limit chunk before accepting it","HTTP bounded JSON body enforces the aggregate limit across separate chunks","HTTP bounded JSON body preserves multibyte UTF-8 characters across byte boundaries","HTTP bounded JSON body rejects invalid UTF-8 instead of silently substituting characters","HTTP bounded JSON body rejects a truncated UTF-8 sequence at the end of the body","HTTP bounded JSON body rejects malformed JSON without retaining the raw body or parse error","HTTP bounded JSON body distinguishes empty invalid JSON from a valid JSON null","HTTP bounded JSON body copies incoming bytes and ignores empty chunks","HTTP bounded JSON body disposes idempotently without allowing subsequent use","HTTP bounded JSON body rejects invalid limits and non-byte inputs","HTTP response ownership tracks the complete lifecycle and releases only after successful teardown","HTTP response ownership closes a response before handoff including the changed-identity path","HTTP response ownership cleans owners registered before dispatch and after dispatch without headers","HTTP response ownership does not release resources on abort until teardown settles","HTTP response ownership joins concurrent completion abort and registry close without duplicate teardown","HTTP response ownership rejects invalid transitions without losing ownership","HTTP response ownership rejects late registrations without taking the caller lease","HTTP response ownership sanitizes failed cleanup and retains the failed lease","HTTP response ownership awaits all siblings even when one teardown fails","HTTP response ownership reports the count of all failed owners without raw errors","HTTP response ownership isolates registries sharing the same manager resource gate","HTTP bounded teardown rejects invalid finite timeout values","HTTP bounded teardown destroys a real unread stream and its dedicated dispatcher","HTTP bounded teardown closes the dispatcher after a fully consumed stream","HTTP bounded teardown rejects completion of a partially consumed stream","HTTP bounded teardown destroys the dispatcher before a response body exists","HTTP bounded teardown waits for actual stream close and dispatcher settlement before releasing the lease","HTTP bounded teardown times out a dispatcher without releasing the failed lease even after late settlement","HTTP bounded teardown times out a stream whose destroy callback has not completed","HTTP bounded teardown observes both cleanup paths when one rejects and sanitizes errors","HTTP bounded teardown returns a successful operation result only after cleanup","HTTP bounded teardown preserves a classified primary failure when cleanup also fails","HTTP bounded teardown does not turn cleanup failure into successful operation completion","HTTP bounded teardown preserves body error classification and sanitizes unknown failures","HTTP bounded teardown accepts only the explicitly supplied abort marker after actual close and dispatcher settlement","HTTP bounded teardown rejects a different stream error even with the exact abort marker message","HTTP bounded teardown retains the lease if dispatcher destruction fails despite the expected abort marker","HTTP phase timer rejects invalid finite phase limits before installing listeners","HTTP phase timer advances phases in order and removes listeners on completion","HTTP phase timer rejects out-of-order transitions and invalid progress","HTTP phase timer aborts on connection timeout","HTTP phase timer aborts on headers timeout","HTTP phase timer aborts an idle body even without a progress callback","HTTP phase timer resets body idle only on positive byte progress","HTTP phase timer does not allow a late progress event to revive an expired body","HTTP phase timer detects a late connect event before a delayed timer callback","HTTP phase timer cannot extend the absolute operation deadline by changing phases","HTTP phase timer sanitizes parent cancellation even when event propagation is stopped","HTTP phase timer handles an already cancelled budget and idempotent close","HTTP phase timer closes without cancelling the parent or leaving a listener","HTTP retry policy uses capped exponential jitter for explicitly eligible operations","HTTP retry policy refuses unsafe replay even when an allowance remains","HTTP retry policy treats changed identity and terminal failures as non-retryable","HTTP retry policy allows at most one eligible authentication replay","HTTP retry policy does not plan a terminal wait when allowance or deadline is exhausted","HTTP retry policy honors valid delay-seconds and HTTP date without shortening them","HTTP retry policy refuses a valid Retry-After that cannot fit the cap or deadline","HTTP retry policy ignores malformed retry hints rather than accepting arbitrary date syntax","HTTP retry policy rejects invalid finite planning inputs","HTTP retry policy waits without spending the allowance before actual dispatch","HTTP retry policy rejects a wait that would consume the entire remaining deadline","HTTP retry policy cancels a pending backoff without leaking raw reasons or spending allowance","HTTP owned Undici JSON GET reads an exact-limit real response and closes the dedicated client","HTTP owned Undici JSON GET bounds and parses non-success response bodies by the same rules","HTTP owned Undici JSON GET rejects oversized real response bytes and destroys the owner","HTTP owned Undici JSON GET rejects malformed JSON without retaining response content","HTTP owned Undici JSON GET rejects unsupported content encoding before handing off the response","HTTP owned Undici JSON GET does not follow a redirect or issue an additional request","HTTP owned Undici JSON GET cancels before response headers and quiesces the actual dispatcher","HTTP owned Undici JSON GET cancels a queued exchange before creating any dispatcher","HTTP owned Undici JSON GET releases the lease if the client factory fails before dispatch","HTTP owned Undici JSON GET does not dispatch if cancellation occurs during client creation","HTTP owned Undici JSON GET aborts an unfinished real body at the operation deadline","HTTP direct verified HTTPS accepts a trusted IP SAN without sending a DNS SNI name","HTTP direct verified HTTPS binds an explicit DNS identity and SNI when connecting to an IP","HTTP direct verified HTTPS rejects a trusted certificate with the wrong IP identity before HTTP dispatch","HTTP direct verified HTTPS rejects an incorrect explicit DNS identity before HTTP dispatch","HTTP direct verified HTTPS rejects an untrusted fixture certificate without weakening TLS verification","HTTP direct verified HTTPS rejects non-HTTPS and credential-bearing or non-origin configuration","HTTP direct verified HTTPS refuses creation after the parent operation has been cancelled","HTTP direct mutual TLS authenticates the exact trusted client certificate and verifies the server","HTTP direct mutual TLS rejects a missing client certificate without HTTP dispatch","HTTP direct mutual TLS rejects an untrusted client certificate without HTTP dispatch","HTTP direct mutual TLS does not waive server trust when valid client credentials are supplied","HTTP direct mutual TLS rejects mismatched certificate and private key before creating a dispatcher","HTTP direct mutual TLS rejects incomplete empty and malformed client credential pairs without raw errors","HTTP scoped Kubernetes API TLS uses verified TLS by default and with explicit false without warning","HTTP scoped Kubernetes API TLS permits only explicit opt-in for the configured HTTPS API and warns once per factory","HTTP scoped Kubernetes API TLS does not alter verification of the direct factory or another configured API","HTTP scoped Kubernetes API TLS does not accept plaintext or invalid origins even with explicit opt-in","HTTP scoped Kubernetes API TLS preserves paired client authentication with the scoped exception","HTTP direct TLS connector ownership remediation waits for actual local socket close before lease release on caller cancellation during TLS","HTTP direct TLS connector ownership remediation waits for actual local socket close before lease release on the operation deadline during TLS","HTTP direct TLS connector ownership remediation waits for actual local socket close before lease release on successful HTTPS","HTTP direct TLS connector ownership remediation holds a lease until a controlled delayed close event even when dispatcher destroy resolves","HTTP direct TLS connector ownership remediation retains the failed lease when local close misses the teardown bound despite late close","HTTP direct TLS connector ownership remediation fails closed if a connector does not return a socket","HTTP HTTPS proxy selection prefers an explicit proxy over both bypass and environment proxy","HTTP HTTPS proxy selection supports an explicit direct choice without reading environment rules","HTTP HTTPS proxy selection uses lowercase variables in preference to uppercase variables","HTTP HTTPS proxy selection falls back to the HTTP proxy only when no HTTPS proxy is selected","HTTP HTTPS proxy selection matches exact domain and label-boundary suffixes case insensitively","HTTP HTTPS proxy selection matches subdomain wildcards but not their apex","HTTP HTTPS proxy selection honors wildcard and port-specific bypass using effective HTTPS port","HTTP HTTPS proxy selection matches IP literals exactly including normalized IPv6 and bracketed ports","HTTP HTTPS proxy selection rejects malformed or unsupported bypass rules rather than broadening bypass","HTTP HTTPS proxy selection rejects invalid selected proxy without falling back or exposing credentials","HTTP HTTPS proxy selection retains the selected proxy credential URL only for the transport consumer","HTTP HTTPS proxy selection rejects every ASCII control character and backslash before URL normalization","HTTP HTTPS proxy selection rejects non-HTTPS and non-origin destinations before any route selection","HTTP verified proxy CONNECT tunnels through an HTTP proxy with credentials only on CONNECT","HTTP verified proxy CONNECT verifies independent HTTPS proxy and target certificates","HTTP verified proxy CONNECT rejects an untrusted HTTPS proxy before CONNECT or target dispatch","HTTP verified proxy CONNECT rejects an untrusted target despite a verified HTTPS proxy","HTTP verified proxy CONNECT rejects a trusted target certificate with the wrong identity","HTTP verified proxy CONNECT does not fall back to direct dispatch after a CONNECT rejection","HTTP verified proxy CONNECT rejects invalid destination and proxy trust before construction","HTTP owned proxy JSON GET holds the reservation through actual HTTPS proxy exchange cleanup","HTTP owned proxy JSON GET sanitizes CONNECT rejection and releases the reservation without fallback","HTTP owned proxy JSON GET bounds actual tunneled response bytes and destroys the exchange","HTTP owned proxy JSON GET disposes an unsupported encoding before tunneled response handoff","HTTP owned proxy JSON GET cancels while CONNECT is waiting for its response without leaking a permit","HTTP owned proxy JSON GET aborts an unfinished tunneled body at the operation deadline","HTTP owned proxy JSON GET cancels a queued proxy exchange before factory construction","HTTP destination mutual TLS through CONNECT authenticates the destination through HTTP CONNECT with the paired client certificate","HTTP destination mutual TLS through CONNECT confines the destination client certificate to destination TLS even if the HTTPS proxy requests one","HTTP destination mutual TLS through CONNECT rejects a missing destination client certificate without HTTP dispatch","HTTP destination mutual TLS through CONNECT rejects an untrusted destination client certificate without HTTP dispatch","HTTP destination mutual TLS through CONNECT does not waive destination trust when valid client credentials are supplied","HTTP destination mutual TLS through CONNECT rejects mismatched and malformed client credential pairs before proxy construction","HTTP scoped Kubernetes API TLS through CONNECT requires verified destination TLS by default","HTTP scoped Kubernetes API TLS through CONNECT allows an explicit wrong-identity target exception only for its bound factory","HTTP scoped Kubernetes API TLS through CONNECT does not waive HTTPS proxy trust or fall back to the destination","HTTP scoped Kubernetes API TLS through CONNECT preserves destination mutual TLS and withholds its credentials from the proxy","HTTP scoped Kubernetes API TLS through CONNECT snapshots trust and keeps independent verified factories isolated","HTTP scoped Kubernetes API TLS through CONNECT rejects nonboolean opt-in and invalid configuration before warning","HTTP scoped Kubernetes API TLS through CONNECT cancels a waiting CONNECT and releases ownership without direct fallback","HTTP actual Undici phase event characterization observes direct verified TLS before target headers and positive body progress","HTTP actual Undici phase event characterization observes direct TLS rejection without target HTTP dispatch","HTTP actual Undici phase event characterization separates HTTP CONNECT completion from destination TLS and target response","HTTP actual Undici phase event characterization separates HTTPS proxy TLS from destination TLS and target response","HTTP actual Undici phase event characterization observes failed destination TLS after successful CONNECT without target HTTP dispatch","HTTP actual Undici phase event characterization observes failed HTTPS proxy TLS without tunnel or target dispatch","HTTP pending direct TLS ownership characterization observes caller cancellation while the published direct TLS connector is still handshaking","HTTP pending direct TLS ownership characterization observes caller cancellation with a stock Undici connector returning its socket","HTTP pending direct TLS ownership characterization observes absolute deadline while the published direct TLS connector is still handshaking"]
                need(result['stats']['tests']==len(expected_titles)==result['stats']['passes'] and result['stats']['failures']==0 and result['stats']['pending']==0,'focused test outcomes differ')
                need([t['fullTitle'] for t in result['tests']]==expected_titles==[t['fullTitle'] for t in result['passes']] and not result['failures'] and not result['pending'],'focused test identity mismatch')
                observations=[json_strict(line) for line in safe(run,'phase-observations.jsonl').read_bytes().splitlines()]
                need([r['label'] for r in observations]==['direct-success','direct-tls-rejected','http-proxy-success','https-proxy-success','destination-tls-rejected','proxy-tls-rejected'],'phase observation identity mismatch')
                need(all(set(r)=={'label','events'} and r['events'] and all(re.fullmatch(r'(?:target|proxy):(?:create|before|connected|connect-error|send|headers:[0-9]{3}|body|end|error|tunnel)',e) for e in r['events']) for r in observations),'unexpected phase observation data')
                need(safe(run,'phase-observations.jsonl').read_bytes()==safe(prior_phase_events,'phase-observations.jsonl').read_bytes(),'prior actual event sequences changed')
                pending=[json_strict(line) for line in safe(run,'pending-tls-observations.jsonl').read_bytes().splitlines()]
                need([r['label'] for r in pending]==['published-cancel','stock-cancel','published-deadline'],'pending TLS observation identity mismatch')
                for r in pending:
                    need(set(r)=={'label','primary','failedOwners','peerCount','helloRecord','helloAt','cancelledAt','settledAt','sampledAt','peerOpenAtSettlement','peerOpenAfter250ms','reservationAtSettlement','closedAt','observedEndAt','peerClosedBeforeFixtureCleanup'},'pending TLS observation schema differs')
                    need(r['primary']==('deadline' if r['label']=='published-deadline' else 'cancelled') and r['peerCount']==1 and r['helloRecord'] is True and r['failedOwners'] in (0,1) and r['reservationAtSettlement']==r['failedOwners'],'pending TLS classification/lease mismatch')
                    need(all(type(r[k]) is int and r[k]>=0 for k in ('helloAt','settledAt','sampledAt','observedEndAt')) and r['helloAt']<=r['settledAt']<=r['sampledAt']<=r['observedEndAt'],'pending TLS chronology differs')
                    need((r['cancelledAt'] is None if r['label']=='published-deadline' else type(r['cancelledAt']) is int and r['helloAt']<=r['cancelledAt']<=r['settledAt']),'pending TLS cancellation chronology differs')
                    need(all(type(r[k]) is bool for k in ('peerOpenAtSettlement','peerOpenAfter250ms','peerClosedBeforeFixtureCleanup')),'pending TLS peer status differs')
                    need((type(r['closedAt']) is int and r['helloAt']<=r['closedAt']<=r['observedEndAt']) if r['peerClosedBeforeFixtureCleanup'] else r['closedAt'] is None,'pending TLS close observation differs')
                final=stage_inventory(work);write('candidate-final.json',final);need(final==compile_inventory,'lint or tests changed candidate tree')
                summary={'status':'COLLECTED_NOT_ACCEPTED','classification':'direct-tls-connector-ownership-remediation-candidate','published_identities':published_ids,'candidate_identities':candidate_ids,'undici_source_identities':source_ids,'test_titles':expected_titles,'test_count':len(expected_titles),'new_cases':6,'repeated_cases':168,'limits':['Candidate direct socket ownership: preserve native return, await local close before owned JSON lease release, retain failed lease on missing close or unproven connector return. Actual TLS cancellation/deadline/success plus synthetic delayed-close, timeout and missing-return controls; prior diagnostics repeated, not new counts. No phase timer wiring, proxy socket ownership, concurrent same-origin proof, SDK integration or security acceptance. Strict temporary cleanup and prior evidence retained.']}
                write('direct-ownership-summary.json',summary)
                return summary
            finally:
                write('candidate-end.json',stage_inventory(work))
                write('direct-ownership-tmp-end.json',temp_inventory(tmp))
                prior_pending_tls_tmp_after=temp_inventory(prior_pending_tls_tmp);write('prior-pending-tls-tmp-after.json',prior_pending_tls_tmp_after);need(prior_pending_tls_tmp_after==prior_pending_tls_tmp_before,'accepted pending TLS temporary metadata changed')
                prior_pending_tls_after=stage_inventory(prior_pending_tls_tree);write('prior-pending-tls-after.json',prior_pending_tls_after);need(prior_pending_tls_after==prior_pending_tls_before,'accepted pending TLS tree changed')
                prior_phase_events_tmp_after=temp_inventory(prior_phase_events_tmp);write('prior-phase-events-tmp-after.json',prior_phase_events_tmp_after);need(prior_phase_events_tmp_after==prior_phase_events_tmp_before,'accepted phase-event temporary metadata changed')
                prior_phase_events_after=stage_inventory(prior_phase_events_tree);write('prior-phase-events-after.json',prior_phase_events_after);need(prior_phase_events_after==prior_phase_events_before,'accepted phase-event tree changed')
                prior_proxy_scoped_tmp_after=temp_inventory(prior_proxy_scoped_tmp);write('prior-proxy-scoped-tmp-after.json',prior_proxy_scoped_tmp_after);need(prior_proxy_scoped_tmp_after==prior_proxy_scoped_tmp_before,'accepted scoped CONNECT temporary metadata changed')
                prior_proxy_scoped_after=stage_inventory(prior_proxy_scoped_tree);write('prior-proxy-scoped-after.json',prior_proxy_scoped_after);need(prior_proxy_scoped_after==prior_proxy_scoped_before,'accepted scoped CONNECT tree changed')
                prior_proxy_mutual_tmp_after=temp_inventory(prior_proxy_mutual_tmp);write('prior-proxy-mutual-tmp-after.json',prior_proxy_mutual_tmp_after);need(prior_proxy_mutual_tmp_after==prior_proxy_mutual_tmp_before,'accepted mutual CONNECT temporary metadata changed')
                prior_proxy_mutual_after=stage_inventory(prior_proxy_mutual_tree);write('prior-proxy-mutual-after.json',prior_proxy_mutual_after);need(prior_proxy_mutual_after==prior_proxy_mutual_before,'accepted mutual CONNECT tree changed')
                prior_owned_proxy_tmp_after=temp_inventory(prior_owned_proxy_tmp);write('prior-owned-proxy-tmp-after.json',prior_owned_proxy_tmp_after);need(prior_owned_proxy_tmp_after==prior_owned_proxy_tmp_before,'accepted owned proxy temporary metadata changed')
                prior_owned_proxy_after=stage_inventory(prior_owned_proxy_tree);write('prior-owned-proxy-after.json',prior_owned_proxy_after);need(prior_owned_proxy_after==prior_owned_proxy_before,'accepted owned proxy tree changed')
                prior_connect_tmp_after=temp_inventory(prior_connect_tmp);write('prior-connect-tmp-after.json',prior_connect_tmp_after);need(prior_connect_tmp_after==prior_connect_tmp_before,'accepted CONNECT temporary metadata changed')
                prior_connect_after=stage_inventory(prior_connect_tree);write('prior-connect-after.json',prior_connect_after);need(prior_connect_after==prior_connect_before,'accepted CONNECT tree changed')
                prior_proxy_r2_tmp_after=temp_inventory(prior_proxy_r2_tmp);write('prior-proxy-r2-tmp-after.json',prior_proxy_r2_tmp_after);need(prior_proxy_r2_tmp_after==prior_proxy_r2_tmp_before,'accepted proxy selection temporary metadata changed')
                prior_proxy_r2_after=stage_inventory(prior_proxy_r2_tree);write('prior-proxy-r2-after.json',prior_proxy_r2_after);need(prior_proxy_r2_after==prior_proxy_r2_before,'accepted proxy selection tree changed')
                prior_proxy_r1_tmp_after=temp_inventory(prior_proxy_r1_tmp);write('prior-proxy-r1-tmp-after.json',prior_proxy_r1_tmp_after);need(prior_proxy_r1_tmp_after==prior_proxy_r1_tmp_before,'R1 proxy selection temporary directory changed')
                prior_proxy_r1_after=stage_inventory(prior_proxy_r1_tree);write('prior-proxy-r1-after.json',prior_proxy_r1_after);need(prior_proxy_r1_after==prior_proxy_r1_before,'R1 proxy selection physical tree changed')
                prior_scoped_tmp_after=temp_inventory(prior_scoped_tmp);write('prior-scoped-tmp-after.json',prior_scoped_tmp_after);need(prior_scoped_tmp_after==prior_scoped_tmp_before,'accepted scoped TLS temporary metadata changed')
                prior_scoped_after=stage_inventory(prior_scoped_tree);write('prior-scoped-after.json',prior_scoped_after);need(prior_scoped_after==prior_scoped_before,'accepted scoped TLS tree changed')
                prior_mutual_r2_tmp_after=temp_inventory(prior_mutual_r2_tmp);write('prior-mutual-r2-tmp-after.json',prior_mutual_r2_tmp_after);need(prior_mutual_r2_tmp_after==prior_mutual_r2_tmp_before,'R2 temporary metadata changed')
                prior_mutual_r2_after=stage_inventory(prior_mutual_r2_tree);write('prior-mutual-r2-after.json',prior_mutual_r2_after);need(prior_mutual_r2_after==prior_mutual_r2_before,'accepted R2 mutual TLS tree changed')
                prior_mutual_tmp_after=temp_inventory(prior_mutual_tmp);write('prior-mutual-r1-tmp-after.json',prior_mutual_tmp_after);need(prior_mutual_tmp_after==prior_mutual_tmp_before,'R1 temporary metadata changed')
                prior_mutual_after=stage_inventory(prior_mutual_tree);write('prior-mutual-r1-after.json',prior_mutual_after);need(prior_mutual_after==prior_mutual_before,'R1 mutual TLS tree changed')
                prior_direct_tls_after=stage_inventory(prior_direct_tls_tree);write('prior-direct-tls-after.json',prior_direct_tls_after);need(prior_direct_tls_after==prior_direct_tls_before,'accepted direct TLS tree changed')
                prior_transport_after=stage_inventory(prior_transport_tree);write('prior-transport-after.json',prior_transport_after);need(prior_transport_after==prior_transport_before,'accepted transport replay tree changed')
                prior_undici_r2_after=stage_inventory(prior_undici_r2_tree);write('prior-undici-r2-after.json',prior_undici_r2_after);need(prior_undici_r2_after==prior_undici_r2_before,'accepted R2 tree changed')
                prior_undici_after=stage_inventory(prior_undici_tree);write('prior-undici-r1-after.json',prior_undici_after);need(prior_undici_after==prior_undici_before,'R1 Undici tree changed')
                prior_retry_after=stage_inventory(prior_retry_tree);write('prior-retry-after.json',prior_retry_after);need(prior_retry_after==prior_retry_before,'accepted retry tree changed')
                prior_phase_after=stage_inventory(prior_phase_tree);write('prior-phase-after.json',prior_phase_after);need(prior_phase_after==prior_phase_before,'accepted phase tree changed')
                prior_teardown_after=stage_inventory(prior_teardown_tree);write('prior-teardown-after.json',prior_teardown_after);need(prior_teardown_after==prior_teardown_before,'accepted teardown tree changed')
                prior_owner_after=stage_inventory(prior_owner_tree);write('prior-owner-after.json',prior_owner_after);need(prior_owner_after==prior_owner_before,'accepted ownership tree changed')
                prior_json_after=stage_inventory(prior_json_tree);write('prior-json-after.json',prior_json_after);need(prior_json_after==prior_json_before,'accepted JSON tree changed')
                prior_budget_after=stage_inventory(prior_budget_tree);write('prior-budget-after.json',prior_budget_after);need(prior_budget_after==prior_budget_before,'accepted budget tree changed')
                prior_gate_after=stage_inventory(prior_gate_tree);write('prior-gate-after.json',prior_gate_after);need(prior_gate_after==prior_gate_before,'accepted gate tree changed')
                for label,tree in strict_trees.items():
                    after=stage_inventory(tree);write('strict-'+label+'-original-after.json',after);need(after==strict_inventories[label],'accepted strict original changed '+label)
                cache_after=stage_inventory(original_cache);write('original-cache-after.json',cache_after);need(cache_after==cache_before,'original content cache changed')
                prodafter=stage_inventory(prodtree);write('production-original-after.json',prodafter);need(prodafter==prodbefore,'production original changed')
                native_after=stage_inventory(native_tree);write('native-original-after.json',native_after);need(native_after==native_before,'accepted native original changed')
                after_headers=stage_inventory(headers);write('node-headers-after.json',after_headers);need(after_headers==header_inventory,'headers changed')
        finally:
            after=stage_inventory(fresh);write('r2-original-after.json',after);need(after==fresh_expected,'R2 original changed')
    finally:
        after=stage_inventory(source);write('five-direct-original-after.json',after);need(after==expected,'five-direct original changed')
        after=stage_inventory(orig);write('official-original-after.json',after);need(after==official,'official original changed')
        after=stage_inventory(troot);write('npm-tree-after.json',after);need(after==tool_before,'toolchain changed');toolchain()

before=state(); write('repo-before.json',before)
prior=evidence('before'); d6b,stage_entries=stage_evidence('before')
print('Preflight: exact source, PR26 54441 collection/runtime and 43 maintenance artifact hashes, PR25 96 original manifests + 3 copies, D.6b 419 artifact hashes PASS',flush=True)
stage=checked_dir(d6b,'homes/runtime/nni_node')
physical=stage_inventory(stage); write('stage-before.json',physical)
need(len(physical)==6316 and physical==json_strict(safe(root/sdk_pin[0],'stage-before.json').read_bytes()),'original stage differs from accepted A.2 inventory')
try:
    summary=run_graph()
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
    printf 'D.2a.8k.2b.1 direct TLS connector ownership remediation FAILED; retained partial ZIP.\n' >&2; exit 1
fi
printf 'D.2a.8k.2b.1 direct TLS connector ownership remediation COMPLETE; independent review pending.\n'
