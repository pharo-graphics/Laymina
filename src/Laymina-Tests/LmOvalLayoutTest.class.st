"
I test `LmOvalLayout`: the circle is stretched to the aspect ratio, wide or tall, without making nodes overlap.
"
Class {
	#name : 'LmOvalLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'tests' }
LmOvalLayoutTest >> resultFor: aCount extent: aPoint layout: aLayout [

	| graph |
	graph := LmGraph new.
	graph layout: aLayout.
	graph nodes: (1 to: aCount) extent: [ :each | aPoint ].
	^ graph computeLayout
]

{ #category : 'tests' }
LmOvalLayoutTest >> testAspectRatioStretchesTheCircle [
	"Twelve nodes, one every 30 degrees from the top: the centers span twice as far across as down."

	| extent |
	extent := (self resultFor: 12 extent: 10 @ 10 layout: (LmOvalLayout new
		            aspectRatio: 2;
		            yourself)) extent - (10 @ 10).
	self assert: (extent x / extent y - 2) abs < 0.001
]

{ #category : 'tests' }
LmOvalLayoutTest >> testTallOvalKeepsNodesApart [

	| result |
	result := self resultFor: 8 extent: 30 @ 10 layout: (LmOvalLayout new
		           aspectRatio: 0.5;
		           gap: 2;
		           yourself).
	self assert: result extent y > result extent x.
	1 to: 8 do: [ :i | i + 1 to: 8 do: [ :j | self deny: ((result boundsOfModel: i) intersects: (result boundsOfModel: j)) ] ]
]
