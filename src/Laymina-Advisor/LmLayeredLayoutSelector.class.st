"
I bid `LmSugiyamaLayout`: fit 0.7 when at most a quarter of the edges go back (`LmGraphProfile>>backEdgeRatio`), 0.35 otherwise, nothing without edges. When most edges point one way and at least a fifth of the edges are long and share an end (`LmGraphProfile>>sharedLongEdgeCount`), I also bid a layout with concentrated edges (`LmSugiyamaLayout>>concentrates:`) at 0.65, just below the plain one, so it comes next when browsing the basket. With a target width in the basket (`LmLayoutBasket>>targetWidth:`), I also bid a layout with that `maximumLayerWidth` (`bidWithin:on:`): fit 0.1 when the lower bound of the profile is above it, 0.75 when my narrowest drawing keeps within it, 0.72 when only concentrated edges do, 0.3 otherwise, each reason giving the narrowest width reached. See `LmLayoutAdvisor exampleTargetWidth`. My cost is sweeps times (nodes + edges times the depth), the bends included. See `LmLayoutSelector` for what selectors share and how fits compare.

## Examples

```
LmLayeredLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmLayeredLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'bidding' }
LmLayeredLayoutSelector >> bidConcentratedOn: aBasket [
	"Bid a layered layout with concentrated edges when at least a fifth of the edges are long and share an end: their bends then share trunks and the drawing gets narrower. It bids just below the plain layered layout, which stays the first choice."

	| profile |
	profile := aBasket profile.
	profile backEdgeRatio <= 0.25 ifFalse: [ ^ self ].
	profile sharedLongEdgeCount >= (profile edgeCount / 5) ifFalse: [ ^ self ].
	self
		bid: (self newLayout
			 concentrates: true;
			 yourself)
		fit: 0.65
		because: 'many long edges share an end: concentrated, they share trunks and the drawing is narrower'
		on: aBasket
]

{ #category : 'bidding' }
LmLayeredLayoutSelector >> bidOn: aBasket [

	| profile |
	profile := aBasket profile.
	profile hasEdges ifFalse: [ ^ self ].
	profile backEdgeRatio <= 0.25
		ifTrue: [ self bid: 0.7 because: 'at most a quarter of the edges go back: most edges can point one way' on: aBasket ]
		ifFalse: [ self bid: 0.35 because: 'many edges go back: a layered drawing reverses them' on: aBasket ].
	self bidConcentratedOn: aBasket.
	aBasket targetWidth ifNotNil: [ :width | self bidWithin: width on: aBasket ]
]

{ #category : 'bidding' }
LmLayeredLayoutSelector >> bidWithin: aWidth on: aBasket [
	"Bid a layered layout keeping within aWidth, judged between two bounds: below the lower bound of the profile (LmGraphProfile>>minimumLayerWidthGap:concentrating:) no layered drawing fits; above the narrowest drawing reached (LmSugiyamaLayout>>narrowestWidthOf:, one layout run), plainly or with concentrated edges, the width is kept. In between, the width cannot be reached by this layout."

	| profile layout gap concentrated narrowest |
	profile := aBasket profile.
	layout := self newLayout maximumLayerWidth: aWidth.
	gap := layout nodeGap min: layout edgeGap.
	(profile minimumLayerWidthGap: gap concentrating: true) > aWidth ifTrue: [
		^ self
			  bid: layout
			  fit: 0.1
			  because: ('no layered drawing is {1} wide: a node alone is wider' format: { aWidth })
			  on: aBasket ].
	(profile minimumLayerWidthGap: gap concentrating: false) <= aWidth ifTrue: [
		narrowest := layout narrowestWidthOf: profile level.
		narrowest <= aWidth ifTrue: [
			^ self
				  bid: layout
				  fit: 0.75
				  because: ('keeps within {1}: its narrowest drawing is {2} wide' format: {
					   aWidth.
					   narrowest rounded })
				  on: aBasket ] ].
	concentrated := layout copy concentrates: true.
	narrowest := concentrated narrowestWidthOf: profile level.
	narrowest <= aWidth ifTrue: [
		^ self
			  bid: concentrated
			  fit: 0.72
			  because: ('keeps within {1} with concentrated edges: its narrowest drawing is {2} wide' format: {
				   aWidth.
				   narrowest rounded })
			  on: aBasket ].
	self
		bid: concentrated
		fit: 0.3
		because: ('cannot keep within {1}: its narrowest drawing is {2} wide' format: {
			 aWidth.
			 narrowest rounded })
		on: aBasket
]

{ #category : 'bidding' }
LmLayeredLayoutSelector >> costFor: aProfile [
	"Sweeps times the nodes and the bends: an edge gets a bend in each layer it crosses, up to the depth."

	^ self newLayout sweeps * (aProfile size + (aProfile edgeCount * (aProfile depth max: 1)))
]

{ #category : 'accessing' }
LmLayeredLayoutSelector >> name [

	^ #layered
]

{ #category : 'accessing' }
LmLayeredLayoutSelector >> newLayout [

	^ LmSugiyamaLayout new
]
