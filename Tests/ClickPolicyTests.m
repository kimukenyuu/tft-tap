#import "../Sources/ClickPolicy.h"
#include <assert.h>

int main(void) {
    @autoreleasepool {
        assert(gamePID(@"com.riotgames.league.teamfighttactics", 42) == 42);
        assert(gamePID(@"com.riotgames.LeagueofLegends.GameClient", 42) == 0);
        assert(gamePID(@"com.apple.finder", 42) == 0);
        assert(gamePID(nil, 42) == 0);

        const uint64_t start = 9000000000ULL;
        assert(shouldDelayRelease(42, 42, start, start + 200000));
        assert(shouldDelayRelease(42, 42, start, start + 11999999));
        assert(!shouldDelayRelease(42, 42, start, start + 12000000));
        assert(!shouldDelayRelease(42, 42, start, start + 90000000));
        assert(!shouldDelayRelease(42, 42, start, start - 1));
        assert(!shouldDelayRelease(42, 42, 0, 1));
        assert(!shouldDelayRelease(42, 43, start, start + 1));
        assert(!shouldDelayRelease(0, 0, start, start + 1));
        puts("Click policy tests passed.");
    }
    return 0;
}
