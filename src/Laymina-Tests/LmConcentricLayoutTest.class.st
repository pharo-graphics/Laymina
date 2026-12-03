"
I check that `LmConcentricLayout` puts the nodes with the highest value in the middle and the others on rings growing outward as values decrease, that a ring gathers the values within the level width, that rings never overlap and that equidistant rings are evenly spaced.

## Design Rationale

- Each test builds a small graph and reads distances from the center of the middle ring, measured on the layout result: the tests do not depend on where the drawing is translated.
"
Class {
	#name : 'LmConcentricLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmConcentricLayoutTest >> centerOf: aModel in: aResult [

	^ (aResult boundsOfModel: aModel) floatCenter
]

{ #category : 'private' }
LmConcentricLayoutTest >> distanceOf: aModel from: anotherModel in: aResult [

	^ (self centerOf: aModel in: aResult) distanceTo: (self centerOf: anotherModel in: aResult)
]

{ #category : 'private' }
LmConcentricLayoutTest >> resultOf: aLayout values: anArray [
	"Lay out one node 10 @ 10 per pair (model, value) of anArray, with aLayout reading the values from the pairs; no edges."

	| graph values |
	graph := LmGraph new.
	values := Dictionary new.
	anArray do: [ :each |
		graph addNode: each first extent: 10 @ 10.
		values at: each first put: each last ].
	aLayout value: [ :model | values at: model ].
	graph layout: aLayout.
	^ graph computeLayout
]

{ #category : 'tests' }
LmConcentricLayoutTest >> testASingleNodeIsPlaced [

	| result |
	result := self resultOf: LmConcentricLayout new values: #( #( #a 1 ) ).
	self assert: (result boundsOfModel: #a) extent equals: 10 @ 10
]

{ #category : 'tests' }
LmConcentricLayoutTest >> testCrowdedOuterRingGrowsBeyondTheRingGap [

	| result models inner outer |
	models := (1 to: 40) collect: [ :each | ('n' , each printString) asSymbol ].
	result := self
		          resultOf: (LmConcentricLayout new
			           levelWidth: 1;
			           yourself)
		          values: {
			          { #top. 9 }.
			          { #r1. 5 } } , (models collect: [ :each |
				           {
					           each.
					           1 } ]).
	inner := self distanceOf: #r1 from: #top in: result.
	outer := self distanceOf: #n1 from: #top in: result.
	self assert: outer - inner > (inner + 0.001)
]

{ #category : 'tests' }
LmConcentricLayoutTest >> testCrowdedOuterRingIsEvenlySpacedWhenEquidistant [

	| result models inner outer |
	models := (1 to: 40) collect: [ :each | ('n' , each printString) asSymbol ].
	result := self resultOf: LmConcentricLayout instanceEquidistant values: {
		          { #top. 9 }.
		          { #r1. 5 } } , (models collect: [ :each |
			           {
				           each.
				           1 } ]).
	inner := self distanceOf: #r1 from: #top in: result.
	outer := self distanceOf: #n1 from: #top in: result.
	self assert: (outer - inner - inner) abs < 0.001
]

{ #category : 'tests' }
LmConcentricLayoutTest >> testDefaultLevelWidthIsAQuarterOfTheLargestValue [

	self assert: (LmConcentricLayout new levelWidthFor: #( 8 3 1 )) equals: 2
]

{ #category : 'tests' }
LmConcentricLayoutTest >> testDefaultValueIsTheDegree [

	| graph result distances |
	graph := LmGraph new.
	graph layout: LmConcentricLayout new.
	graph addNode: #a extent: 10 @ 10.
	graph addNode: #hub extent: 10 @ 10.
	#( #b #c #d #e ) do: [ :each | graph addNode: each extent: 10 @ 10 ].
	#( #a #b #c #d #e ) do: [ :each | graph addEdgeFromModel: #hub toModel: each ].
	result := graph computeLayout.
	distances := #( #a #b #c #d #e ) collect: [ :each | self distanceOf: each from: #hub in: result ].
	self assert: distances min > 0.
	self assert: distances max - distances min < 0.001
]

{ #category : 'tests' }
LmConcentricLayoutTest >> testEquidistantRingsAreEvenlySpaced [

	| result models radii |
	models := (1 to: 12) collect: [ :each | ('n' , each printString) asSymbol ].
	result := self
		          resultOf: (LmConcentricLayout new
			           levelWidth: 1;
			           equidistant: true;
			           yourself)
		          values: {
			          { #top. 9 }.
			          { #r1. 5 } } , (models collect: [ :each |
				           {
					           each.
					           1 } ]).
	radii := {
		         0.
		         (self distanceOf: #r1 from: #top in: result).
		         (self distanceOf: #n1 from: #top in: result) }.
	self assert: (radii third - radii second - (radii second - radii first)) abs < 0.001
]

{ #category : 'tests' }
LmConcentricLayoutTest >> testHighestValueIsInTheMiddle [

	| result distances |
	result := self threeRingsResultOf: LmConcentricLayout new.
	distances := #( #a1 #a2 #a3 #a4 #b1 #b6 ) collect: [ :each | self distanceOf: each from: #top in: result ].
	self assert: distances min > 0
]

{ #category : 'tests' }
LmConcentricLayoutTest >> testLowerValuesAreOnOuterRings [

	| result |
	result := self threeRingsResultOf: LmConcentricLayout new.
	self assert: (self distanceOf: #b1 from: #top in: result) > (self distanceOf: #a1 from: #top in: result)
]

{ #category : 'tests' }
LmConcentricLayoutTest >> testNoNodesOverlap [

	| result models |
	result := self threeRingsResultOf: LmConcentricLayout new.
	models := #( #top #a1 #a2 #a3 #a4 #b1 #b2 #b3 #b4 #b5 #b6 ).
	models do: [ :x |
		models do: [ :y | x == y ifFalse: [ self deny: ((result boundsOfModel: x) intersects: (result boundsOfModel: y)) ] ] ]
]

{ #category : 'tests' }
LmConcentricLayoutTest >> testNodesOfARingAreEquallyFarFromTheCenter [

	| result distances |
	result := self threeRingsResultOf: LmConcentricLayout new.
	distances := #( #b1 #b2 #b3 #b4 #b5 #b6 ) collect: [ :each | self distanceOf: each from: #top in: result ].
	self assert: distances max - distances min < 0.001
]

{ #category : 'tests' }
LmConcentricLayoutTest >> testRingsKeepTheRingGapBetweenThem [

	| result inner outer |
	result := self threeRingsResultOf: (LmConcentricLayout new
		           ringGap: 30;
		           yourself).
	inner := self distanceOf: #a1 from: #top in: result.
	outer := self distanceOf: #b1 from: #top in: result.
	self assert: outer - inner >= (30 + (10 @ 10) r - 0.001)
]

{ #category : 'tests' }
LmConcentricLayoutTest >> testValuesWithinTheLevelWidthShareARing [

	| result centerOfFirstRing |
	result := self
		          resultOf: (LmConcentricLayout new
			           levelWidth: 3;
			           yourself)
		          values: #( #( #top 9 ) #( #a 8 ) #( #b 7 ) #( #c 6 ) #( #d 5 ) ).
	centerOfFirstRing := (#( #top #a #b ) inject: 0 @ 0 into: [ :sum :each | sum + (self centerOf: each in: result) ]) / 3.
	self assert: (((#( #top #a #b ) collect: [ :each | (self centerOf: each in: result) distanceTo: centerOfFirstRing ])
		  inject: 0
		  into: [ :max :each | max max: each ])
		 - ((#( #top #a #b ) collect: [ :each | (self centerOf: each in: result) distanceTo: centerOfFirstRing ])
			  inject: 1000
			  into: [ :min :each | min min: each ])) abs < 0.001.
	self assert:
		((self centerOf: #c in: result) distanceTo: centerOfFirstRing) > ((self centerOf: #a in: result) distanceTo: centerOfFirstRing).
	self assert:
		(((self centerOf: #c in: result) distanceTo: centerOfFirstRing) - ((self centerOf: #d in: result) distanceTo: centerOfFirstRing))
			abs < 0.001
]

{ #category : 'private' }
LmConcentricLayoutTest >> threeRingsResultOf: aLayout [
	"Values 9 for #top, 5 for #a1..#a4, 1 for #b1..#b6, with a level width of 2: three rings."

	^ self
		  resultOf: (aLayout
			   levelWidth: 2;
			   yourself)
		  values:
		  #( #( #top 9 ) #( #a1 5 ) #( #a2 5 ) #( #a3 5 ) #( #a4 5 ) #( #b1 1 ) #( #b2 1 ) #( #b3 1 ) #( #b4 1 ) #( #b5 1 ) #( #b6 1 ) )
]
