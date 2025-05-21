.PHONY: all build-container start-container stop-container install html pdf zip clean

all: html pdf

build-container:
	docker build -t pdf-builder .

start-container:
	docker run -d --name pdf-builder --rm -v $$PWD:/data -p8000:8000 pdf-builder

stop-container:
	docker kill pdf-builder

# We use the last version of @asciidoctor/reveal.js that still uses reveal.js 3 because they changed the directory
# layout in version 4 and asciidoctor is still not compatible with the new structure.
install:
	npm install asciidoctor @asciidoctor/reveal.js@4.1.0

svg:
	for f in images/*.pdf; do pdftocairo -svg $$f images/$$(basename $$f .pdf).svg; done

# TODO: Add SVG images generated from PDF images to dependencies
html: grundlagen-computernetze.html

pdf: grundlagen-computernetze.pdf uebungen.pdf

zip: pdf
	zip -r grundlagen-computernetze-`date +%Y%m%d` grundlagen-computernetze.pdf uebungen.pdf traces/

usb: html
	cp -r images traces grundlagen-computernetze.adoc grundlagen-computernetze.html uebungen.adoc /Volumes/CONSTI/Kurse/grundlagen-computernetze/

clean:
	rm -f *.html *.pdf

%.svg: %.pdf
	pdftocairo -svg $^ $@

%.html: %.adoc
	npx asciidoctor-revealjs $^

%.pdf: %.adoc
	docker exec pdf-builder asciidoctor-pdf -a pdf-page-size=A4 -a pdf-page-layout=landscape -a pdf-theme=default-sans -a source-highlighter=rouge /data/$^

grundlagen-computernetze.pdf: grundlagen-computernetze.html
	docker exec pdf-builder cp /data/$^ /root/reveal.js/index.html
	docker exec pdf-builder cp -r /data/images /root/reveal.js/
	open http://localhost:8000/?print-pdf
