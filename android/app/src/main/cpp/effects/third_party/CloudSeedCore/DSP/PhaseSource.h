// Added for this app; not part of CloudSeedCore.
#pragma once

#include <stdint.h>

namespace Cloudseed
{
	// Where each modulated delay's slow wave starts. The library took these from rand(), which differs
	// per platform and is shared between threads. This gives the numbers of macOS's rand() (Park and
	// Miller's generator), so the reverb is the one that was judged by ear there.
	class PhaseSource
	{
	private:
		uint64_t value = 1;

	public:
		static const int Max = 0x7fffffff;

		int Next()
		{
			value = value * 16807 % Max;
			return (int)value;
		}

		void Skip(int count)
		{
			while (count-- > 0)
				Next();
		}
	};
}
