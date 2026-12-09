"
I compare two layout results of the same graph, measure by measure. Results are values, so two layouts, or one layout with two sets of parameters, can be run on the same graph and compared.

For each measure (crossings, bends, edge length, area), a lower value is better: `winnerOf:` answers #first, #second or #tie (equal once rounded), `winsOf:` counts the measures a result is better on, and `summary` answers one line such as 'crossings 0 vs 0 (tie), bends 1 vs 0 (second), ...'. The layout studio shows it when a drawing is pinned.

	| graph sugiyama circle |
	graph := LmSugiyamaLayout sampleCompactLayers graph.
	sugiyama := graph computeLayout.
	graph layout: LmCircleLayout new.
	circle := graph computeLayout.
	(LmResultComparison of: sugiyama and: circle) summary
"
Class {
	#name : 'LmResultComparison',
	#superclass : 'Object',
	#instVars : [
		'first',
		'second',
		'firstMetrics',
		'secondMetrics'
	],
	#category : 'Laymina-Result',
	#package : 'Laymina',
	#tag : 'Result'
}

{ #category : 'instance creation' }
LmResultComparison class >> of: aLayoutResult and: anotherLayoutResult [
	"Answer a comparison of the two results, the first one given being #first."

	^ self new setFirst: aLayoutResult second: anotherLayoutResult
]

{ #category : 'accessing' }
LmResultComparison >> first [

	^ first
]

{ #category : 'accessing' }
LmResultComparison >> firstMetrics [

	^ firstMetrics
]

{ #category : 'comparing' }
LmResultComparison >> firstValueOf: aMeasure [

	^ aMeasure value: firstMetrics
]

{ #category : 'accessing' }
LmResultComparison >> measures [
	"Answer the selectors of the measures compared, each answered by an LmLayoutMetrics; lower is better for each."

	^ #( #crossings #bends #edgeLength #area )
]

{ #category : 'printing' }
LmResultComparison >> nameOf: aMeasure [

	^ aMeasure == #edgeLength
		  ifTrue: [ 'edge length' ]
		  ifFalse: [ aMeasure asString ]
]

{ #category : 'printing' }
LmResultComparison >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		nextPutAll: self summary;
		nextPut: $)
]

{ #category : 'accessing' }
LmResultComparison >> second [

	^ second
]

{ #category : 'accessing' }
LmResultComparison >> secondMetrics [

	^ secondMetrics
]

{ #category : 'comparing' }
LmResultComparison >> secondValueOf: aMeasure [

	^ aMeasure value: secondMetrics
]

{ #category : 'private' }
LmResultComparison >> setFirst: aLayoutResult second: anotherLayoutResult [

	first := aLayoutResult.
	second := anotherLayoutResult.
	firstMetrics := aLayoutResult metrics.
	secondMetrics := anotherLayoutResult metrics
]

{ #category : 'printing' }
LmResultComparison >> summary [
	"Answer one line giving, for each measure, both values and which one is better."

	^ String streamContents: [ :stream |
		  self measures
			  do: [ :each |
				  stream
					  nextPutAll: (self nameOf: each);
					  space;
					  print: (self firstValueOf: each) rounded;
					  nextPutAll: ' vs ';
					  print: (self secondValueOf: each) rounded;
					  nextPutAll: ' (';
					  nextPutAll: (self winnerOf: each);
					  nextPut: $) ]
			  separatedBy: [ stream nextPutAll: ', ' ] ]
]

{ #category : 'comparing' }
LmResultComparison >> winnerOf: aMeasure [
	"Answer #first or #second, the result with the lower value of aMeasure, or #tie when both round to the same value."

	| a b |
	a := (self firstValueOf: aMeasure) rounded.
	b := (self secondValueOf: aMeasure) rounded.
	a = b ifTrue: [ ^ #tie ].
	^ a < b
		  ifTrue: [ #first ]
		  ifFalse: [ #second ]
]

{ #category : 'comparing' }
LmResultComparison >> winsOf: aSymbol [
	"Answer how many measures the result named aSymbol (#first or #second) is better on."

	^ self measures count: [ :each | (self winnerOf: each) == aSymbol ]
]
