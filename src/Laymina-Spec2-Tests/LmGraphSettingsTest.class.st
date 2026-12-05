"
I check that `LmGraphSettings` reads and sets the router of a graph by name, its padding, and the weight and minimum length of all its edges, and that the defaults it describes are those of a new graph.
"
Class {
	#name : 'LmGraphSettingsTest',
	#superclass : 'TestCase',
	#instVars : [
		'graph',
		'settings'
	],
	#category : 'Laymina-Spec2-Tests',
	#package : 'Laymina-Spec2-Tests'
}

{ #category : 'running' }
LmGraphSettingsTest >> setUp [

	super setUp.
	graph := LmGraph new.
	graph nodes: #( #a #b #c ) extent: [ :each | 10 @ 10 ].
	graph addEdgeFromModel: #a toModel: #b.
	graph addEdgeFromModel: #b toModel: #c.
	settings := LmGraphSettings on: graph
]

{ #category : 'tests' }
LmGraphSettingsTest >> testEdgeMinimumLengthSetsEveryEdge [

	settings edgeMinimumLength: 2.
	self assert: (graph edges collect: [ :each | each minimumLength ] as: Set) equals: #( 2 ) asSet.
	self assert: settings edgeMinimumLength equals: 2
]

{ #category : 'tests' }
LmGraphSettingsTest >> testEdgeValuesOfAGraphWithoutEdgesAreTheDefaults [

	settings := LmGraphSettings on: LmGraph new.
	self assert: settings edgeWeight equals: 1.
	self assert: settings edgeMinimumLength equals: 1
]

{ #category : 'tests' }
LmGraphSettingsTest >> testEdgeWeightSetsEveryEdge [

	settings edgeWeight: 3.
	self assert: (graph edges collect: [ :each | each weight ] as: Set) equals: #( 3 ) asSet.
	self assert: settings edgeWeight equals: 3
]

{ #category : 'tests' }
LmGraphSettingsTest >> testEveryDefaultIsThatOfANewGraph [

	| builder |
	builder := LmParameterBuilder new.
	LmGraphSettings parametersOn: builder.
	builder parameters do: [ :each | self assert: (each valueIn: settings) = each default description: each selector ]
]

{ #category : 'tests' }
LmGraphSettingsTest >> testLoopStyle [

	settings loopStyle: #side.
	self assert: graph router loopStyle equals: #side.
	self assert: settings loopStyle equals: #side
]

{ #category : 'tests' }
LmGraphSettingsTest >> testPaddingIsThePaddingOfTheGraph [

	settings padding: 25.
	self assert: graph padding equals: 25
]

{ #category : 'tests' }
LmGraphSettingsTest >> testParallelEnds [

	settings parallelEnds: #spread.
	self assert: graph router parallelEnds equals: #spread.
	self assert: settings parallelEnds equals: #spread
]

{ #category : 'tests' }
LmGraphSettingsTest >> testRoutingChoicesNameEveryRouter [

	| choices |
	choices := (LmGraphSettings parameterOf: #routing) choices.
	self assert: choices asSet equals: #( #straight #polyline #spline #link #taxi #ortho ) asSet
]

{ #category : 'tests' }
LmGraphSettingsTest >> testRoutingKeepsParallelEdgeSettings [

	graph router
		parallelEnds: #shared;
		parallelSpacing: 20.
	settings routing: #polyline.
	self assert: graph router class equals: LmPolylineRouter.
	self assert: graph router parallelEnds equals: #shared.
	self assert: graph router parallelSpacing equals: 20
]

{ #category : 'tests' }
LmGraphSettingsTest >> testRoutingNamesTheRouterOfTheGraph [

	graph router: LmPolylineRouter new.
	self assert: settings routing equals: #polyline
]

{ #category : 'tests' }
LmGraphSettingsTest >> testSettingTheRoutingGivesTheGraphARouterOfThatKind [

	settings routing: #polyline.
	self assert: graph router class identicalTo: LmPolylineRouter
]
