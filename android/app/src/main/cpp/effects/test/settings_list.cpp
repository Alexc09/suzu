// Prints each reference case for make_reference.sh: the original chain's effect numbers and percents.
#include <cstdio>
#include "reference_cases.h"

int main() {
    for (const auto& [name, t] : ReferenceCases()) {
        const float shares[] = {t.vocals, t.width, t.lofi, t.chorus, t.flanger, t.delay};
        for (int e = 0; e < 6; e++)
            if (shares[e] != 0) printf("%d=%g ", e, e == 1 ? 50 + 50 * shares[e] : 100 * shares[e]);
        if (t.reverb > 0) printf("%d=%g ", 6 + t.room, 100 * t.reverb);
        printf("\n");
    }
}
