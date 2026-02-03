# drmcs

Print DRM connector information.

## about

This is a very simple utility for getting DRM connector and card
information in one thing with some simple optional filtering (card and
specific connector).

drmcs stands for "DRM connector status" and is carried over from a bash
script which largely did the same thing.

## build & install

*Requires freepascal 3.2.2 or newer*

```bash
git clone --recurse-submodules https://codeberg.org/funkstill/drmcs && cd drmcs
sudo make install # optionally specify BINDIR=<path> here, default is /usr/bin
```

## plans / todos

- Further filtering options.
	- Only en- or disabled connectors.
	- Only connected or disconnected connectors.
- Option for only displaying card information.
- Disable formatting automatically if output is piped.
- More condensed overview.
	- Only list cards and their connectors with their current status

## license

drmcs is licensed under the ISC license, see the [LICENSE file](/LICENSE) for
more information.