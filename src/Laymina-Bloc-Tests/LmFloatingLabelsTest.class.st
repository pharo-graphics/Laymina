"
I test `LmFloatingLabels` on its own: where a bubble goes beside a node, and its text. The bubbles shown on hover by `LmBlocGraphBuilder` are tested in `LmBlocGraphBuilderTest` (protocol ""tests - floating labels"").
The node is the box 100@100 corner: 120@120 and the bubble 40@10, so every expected place can be computed by hand.
"
Class {
	#name : 'LmFloatingLabelsTest',
	#superclass : 'TestCase',
	#instVars : [
		'labels'
	],
	#category : 'Laymina-Bloc-Tests',
	#package : 'Laymina-Bloc-Tests'
}

{ #category : 'helpers' }
LmFloatingLabelsTest >> boundsAvoiding: aCollection within: aRectangle [

	^ labels
		  boundsFor: 40 @ 10
		  beside: (100 @ 100 corner: 120 @ 120)
		  avoiding: aCollection
		  within: aRectangle
]

{ #category : 'running' }
LmFloatingLabelsTest >> setUp [

	super setUp.
	labels := LmFloatingLabels new
]

{ #category : 'tests' }
LmFloatingLabelsTest >> testACoveredSideIsSkipped [

	self assert: (self boundsAvoiding: { (95 @ 80 corner: 105 @ 90) } within: nil) equals: (124 @ 105 corner: 164 @ 115)
]

{ #category : 'tests' }
LmFloatingLabelsTest >> testASideLeavingTheLimitIsSkipped [

	self assert: (self boundsAvoiding: #(  ) within: (0 @ 95 corner: 500 @ 500)) equals: (124 @ 105 corner: 164 @ 115)
]

{ #category : 'tests' }
LmFloatingLabelsTest >> testSidesAreTriedInTheGivenOrder [

	labels sides: #( #left #top ).
	self assert: (self boundsAvoiding: #(  ) within: nil) equals: (56 @ 105 corner: 96 @ 115)
]

{ #category : 'tests' }
LmFloatingLabelsTest >> testTheLabelGoesAboveWhenThereIsRoom [

	self assert: (self boundsAvoiding: #(  ) within: nil) equals: (90 @ 86 corner: 130 @ 96)
]

{ #category : 'tests' }
LmFloatingLabelsTest >> testTheLabelGoesBelowThenLeft [

	self assert: (self boundsAvoiding: { (98 @ 80 corner: 170 @ 112) } within: nil) equals: (90 @ 124 corner: 130 @ 134).
	self assert: (self boundsAvoiding: { (98 @ 80 corner: 170 @ 140) } within: nil) equals: (56 @ 105 corner: 96 @ 115)
]

{ #category : 'tests' }
LmFloatingLabelsTest >> testTheTextCanBeChosen [

	labels text: [ :model | model asUppercase ].
	self assert: (labels textOf: 'set') equals: 'SET'
]

{ #category : 'tests' }
LmFloatingLabelsTest >> testTheTextIsThePrintStringOfTheModel [

	self assert: (labels textOf: #Set) equals: #Set printString
]

{ #category : 'tests' }
LmFloatingLabelsTest >> testWithoutAFreeSideTheLabelGoesOnTheFirstSide [

	self assert: (self boundsAvoiding: { (0 @ 0 corner: 300 @ 300) } within: nil) equals: (90 @ 86 corner: 130 @ 96)
]
