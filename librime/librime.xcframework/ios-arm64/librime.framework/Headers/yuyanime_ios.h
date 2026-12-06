#ifndef YUYANIME_IOS_H_
#define YUYANIME_IOS_H_

#include <stdbool.h>
#include "rime_api.h"

#ifdef __cplusplus
extern "C" {
#endif

// 授权校验通过后才会真正启动引擎；未授权时返回 false
bool YYIRimeSetup(RimeTraits *traits);
bool YYIRimeStartMaintenance(bool full_check);
bool YYIIsLicensed(void);

#ifdef __cplusplus
}
#endif

#endif  // YUYANIME_IOS_H_
