"
I test `LmCenteredCircleLayout`: the chosen node is in the middle, the others around it at the same distance, without touching it.
"
Class {
	#name : 'LmCenteredCircleLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'tests' }
LmCenteredCircleLayoutTest >> starOf: aHubExtent layout: aLayout [
	"Answer the layout result of five leaves 10 @ 10 and, added third, a hub of aHubExtent joined to each of them."

	| graph |
	graph := LmGraph new.
	graph layout: aLayout.
	graph addNode: #a extent: 10 @ 10.
	graph addNode: #b extent: 10 @ 10.
	graph addNode: #hub extent: aHubExtent.
	#( #c #d #e ) do: [ :each | graph addNode: each extent: 10 @ 10 ].
	#( #a #b #c #d #e ) do: [ :each | graph addEdgeFromModel: #hub toModel: each ].
	^ graph computeLayout
]

{ #category : 'tests' }
LmCenteredCircleLayoutTest >> testFirstNodeCanBeTheCenter [

	| result first distances |
	result := self starOf: 10 @ 10 layout: (LmCenteredCircleLayout new
		           center: #first;
		           yourself).
	first := (result boundsOfModel: #a) floatCenter.
	distances := #( #b #hub #c #d #e ) collect: [ :each | (result boundsOfModel: each) floatCenter distanceTo: first ].
	self assert: distances max - distances min < 0.001
]

{ #category : 'tests' }
LmCenteredCircleLayoutTest >> testLargeCenterKeepsTheGapToTheOthers [

	| result hub |
	result := self starOf: 100 @ 100 layout: (LmCenteredCircleLayout new
		           gap: 5;
		           yourself).
	hub := result boundsOfModel: #hub.
	#( #a #b #c #d #e ) do: [ :each | self deny: ((result boundsOfModel: each) intersects: hub) ]
]

{ #category : 'tests' }
LmCenteredCircleLayoutTest >> testMostConnectedNodeIsInTheMiddle [

	| result hub distances |
	result := self starOf: 10 @ 10 layout: LmCenteredCircleLayout new.
	hub := (result boundsOfModel: #hub) floatCenter.
	distances := #( #a #b #c #d #e ) collect: [ :each | (result boundsOfModel: each) floatCenter distanceTo: hub ].
	self assert: distances min > 0.
	self assert: distances max - distances min < 0.001
]
