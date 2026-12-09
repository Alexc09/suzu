/*
Copyright (c) 2024 Ghost Note Engineering Ltd

Permission is hereby granted, free of charge, to any person obtaining a copy of
this software and associated documentation files (the "Software"), to deal in
the Software without restriction, including without limitation the rights to
use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies
of the Software, and to permit persons to whom the Software is furnished to do
so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
*/

#pragma once

#include "Lp1.h"
#include "ModulatedDelay.h"
#include "AllpassDiffuser.h"
#include "Biquad.h"
#include <algorithm>
#include <string.h>
#include <vector>

namespace Cloudseed
{
	// The line's feedback waits a fixed time, however many samples each Process call brings. (The
	// library waited one call, so its sound changed with the buffer size.)
	class FeedbackBuffer
	{
		std::vector<float> buffer;
		int index = 0;

	public:
		void SetLength(int samples)
		{
			buffer.assign(samples, 0.0f);
			index = 0;
		}

		void Reset()
		{
			Utils::ZeroBuffer(buffer.data(), (int)buffer.size());
		}

		// Read the oldest samples, then Replace them with as many new ones; never more than the length.
		void Read(float* destination, int count) const
		{
			const int first = std::min(count, (int)buffer.size() - index);
			memcpy(destination, &buffer[index], first * sizeof(float));
			memcpy(destination + first, buffer.data(), (count - first) * sizeof(float));
		}

		void Replace(const float* source, int count)
		{
			const int first = std::min(count, (int)buffer.size() - index);
			memcpy(&buffer[index], source, first * sizeof(float));
			memcpy(buffer.data(), source + first, (count - first) * sizeof(float));
			index = (index + count) % (int)buffer.size();
		}
	};

	class DelayLine
	{
	private:
		ModulatedDelay delay;
		AllpassDiffuser diffuser;
		Biquad lowShelf;
		Biquad highShelf;
		Lp1 lowPass;
		FeedbackBuffer feedbackBuffer;
		float feedback;

	public:
		bool DiffuserEnabled = false;
		bool LowShelfEnabled = false;
		bool HighShelfEnabled = false;
		bool CutoffEnabled = false;
		bool TapPostDiffuser = false;

		DelayLine() :
			lowShelf(Biquad::FilterType::LowShelf, 48000),
			highShelf(Biquad::FilterType::HighShelf, 48000)
		{
			feedback = 0;

			lowShelf.SetGainDb(-20);
			lowShelf.Frequency = 20;

			highShelf.SetGainDb(-20);
			highShelf.Frequency = 19000;

			lowPass.SetCutoffHz(1000);
			lowShelf.Update();
			highShelf.Update();
			SetSamplerate(48000);
			SetDiffuserSeed(1, 0.0);
		}

		void SetSamplerate(int samplerate)
		{
			diffuser.SetSamplerate(samplerate);
			lowPass.SetSamplerate(samplerate);
			lowShelf.SetSamplerate(samplerate);
			highShelf.SetSamplerate(samplerate);
		}

		void SetDiffuserSeed(int seed, float crossSeed)
		{
			diffuser.SetSeed(seed);
			diffuser.SetCrossSeed(crossSeed);
		}

		void SetDelay(int delaySamples)
		{
			delay.SampleDelay = delaySamples;
		}

		void SetFeedback(float feedb)
		{
			feedback = feedb;
		}

		void SetDiffuserDelay(int delaySamples)
		{
			diffuser.SetDelay(delaySamples);
		}

		void SetDiffuserFeedback(float feedb)
		{
			diffuser.SetFeedback(feedb);
		}

		void SetDiffuserStages(int stages)
		{
			diffuser.Stages = stages;
		}

		void SetLowShelfGain(float gainDb)
		{
			lowShelf.SetGainDb(gainDb);
			lowShelf.Update();
		}

		void SetLowShelfFrequency(float frequency)
		{
			lowShelf.Frequency = frequency;
			lowShelf.Update();
		}

		void SetHighShelfGain(float gainDb)
		{
			highShelf.SetGainDb(gainDb);
			highShelf.Update();
		}

		void SetHighShelfFrequency(float frequency)
		{
			highShelf.Frequency = frequency;
			highShelf.Update();
		}

		void SetCutoffFrequency(float frequency)
		{
			lowPass.SetCutoffHz(frequency);
		}

		void SetLineModAmount(float amount)
		{
			delay.ModAmount = amount;
		}

		void SetLineModRate(float rate)
		{
			delay.ModRate = rate;
		}

		void SetDiffuserModAmount(float amount)
		{
			diffuser.SetModulationEnabled(amount > 0.0);
			diffuser.SetModAmount(amount);
		}

		void SetDiffuserModRate(float rate)
		{
			diffuser.SetModRate(rate);
		}

		void SetInterpolationEnabled(bool value)
		{
			diffuser.SetInterpolationEnabled(value);
		}

		void Process(float* input, float* output, int bufSize)
		{
			float tempBuffer[BUFFER_SIZE];
			feedbackBuffer.Read(tempBuffer, bufSize);

			for (int i = 0; i < bufSize; i++)
				tempBuffer[i] = input[i] + tempBuffer[i] * feedback;

			delay.Process(tempBuffer, tempBuffer, bufSize);
			
			if (!TapPostDiffuser)
				Utils::Copy(output, tempBuffer, bufSize);
			if (DiffuserEnabled)
				diffuser.Process(tempBuffer, tempBuffer, bufSize);
			if (LowShelfEnabled)
				lowShelf.Process(tempBuffer, tempBuffer, bufSize);
			if (HighShelfEnabled)
				highShelf.Process(tempBuffer, tempBuffer, bufSize);
			if (CutoffEnabled)
				lowPass.Process(tempBuffer, tempBuffer, bufSize);

			feedbackBuffer.Replace(tempBuffer, bufSize);

			if (TapPostDiffuser)
				Utils::Copy(output, tempBuffer, bufSize);
		}

		// Call once, after everything is set and before Process. Allocates.
		void FitBuffers(PhaseSource& phases, int feedbackWaitSamples)
		{
			delay.FitBuffer(phases);
			diffuser.FitBuffers(phases, DiffuserEnabled);
			feedbackBuffer.SetLength(feedbackWaitSamples);
		}

		void ClearDiffuserBuffer()
		{
			diffuser.ClearBuffers();
		}

		void ClearBuffers()
		{
			delay.ClearBuffers();
			diffuser.ClearBuffers();
			lowShelf.ClearBuffers();
			highShelf.ClearBuffers();
			lowPass.Output = 0;
			feedbackBuffer.Reset();
		}
	};
}
