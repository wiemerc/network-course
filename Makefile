.PHONY: all build-container start-container stop-container install svg html pdf zip usb clean

SVG_FILES_FROM_PDF := $(patsubst %.pdf,%.svg,$(wildcard images/*.pdf))
SVG_FILES_FROM_DRAWIO := $(patsubst %.drawio,%.svg,$(wildcard images/*.drawio))

all: html pdf

build-container:
	podman build -t pdf-builder .

start-container:
	podman run -d --name pdf-builder --rm -v $$PWD:/data -p8000:8000 pdf-builder

stop-container:
	podman kill pdf-builder

# We use the last version of @asciidoctor/reveal.js that still uses reveal.js 3 because they changed the directory
# layout in version 4 and asciidoctor is still not compatible with the new structure.
install:
	npm install asciidoctor @asciidoctor/reveal.js@4.1.0
	sudo dnf install https://github.com/jgraph/drawio-desktop/releases/download/v32.8.0/drawio-x86_64-32.8.0.rpm

svg: $(SVG_FILES_FROM_DRAWIO) $(SVG_FILES_FROM_PDF)

html: grundlagen-computernetze.html svg

pdf: grundlagen-computernetze.pdf

zip: pdf
	zip -r grundlagen-computernetze-`date +%Y%m%d` grundlagen-computernetze.pdf traces/

usb: html
	cp -r theme images traces grundlagen-computernetze.adoc grundlagen-computernetze.html /Volumes/CONSTI/Kurse/grundlagen-computernetze/

clean:
	rm -f *.html *.pdf

%.svg: %.drawio
	drawio --export --format svg --crop --embed-svg-fonts false --transparent --output $@ $<

%.svg: %.pdf
	pdftocairo -svg $^ $@

%.html: %.adoc
	npx asciidoctor-revealjs $^

%.pdf: %.adoc
	podman exec pdf-builder asciidoctor-pdf -a pdf-page-size=A4 -a pdf-page-layout=landscape -a pdf-theme=default-sans -a source-highlighter=rouge /data/$^

grundlagen-computernetze.pdf: grundlagen-computernetze.html
	podman exec pdf-builder cp /data/$^ /root/reveal.js/index.html
	podman exec pdf-builder cp -r /data/theme /data/images /root/reveal.js/
	open http://localhost:8000/?print-pdf
