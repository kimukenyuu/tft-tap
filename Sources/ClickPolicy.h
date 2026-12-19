#pragma once
#import <Foundation/Foundation.h>

static inline pid_t gamePID(NSString *bundleID, pid_t pid) {
    return [bundleID isEqualToString:@"com.riotgames.league.teamfighttactics"] ? pid : 0;
}

// CGEvent timestamps are in nanoseconds. Zero means no eligible press.
static inline BOOL shouldDelayRelease(pid_t owner, pid_t current, uint64_t down, uint64_t up) {
    return owner > 0 && owner == current && down != 0 && up >= down
        && up - down < 12 * NSEC_PER_MSEC;
}
